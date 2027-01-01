{
  perSystem =
    { lib, pkgs, ... }:
    let
      jq = lib.getExe pkgs.jq;
      nix-preview = pkgs.writeShellScriptBin "nix-preview" ''
        set -euo pipefail

        usage() {
          cat <<'EOF'
        Usage: nix-preview [flake-path]

        Compares package versions evaluated for the current host against /run/current-system
        without building or downloading candidate packages. Run `nfu` / `nix flake update`
        first to preview newer versions.
        EOF
        }

        if (( $# > 1 )); then
          usage >&2
          exit 2
        fi
        if [[ ''${1:-} == --help || ''${1:-} == -h ]]; then
          usage
          exit 0
        fi
        if [[ ''${1:-} == -* || ''${1:-} == *'#'* ]]; then
          usage >&2
          exit 2
        fi

        flake=''${1:-.}
        host=$(< /proc/sys/kernel/hostname)
        current=$(readlink -e /run/current-system)

        reset=''' bold=''' cyan=''' dim=''' yellow=''' green='''
        if [[ -t 1 && ''${TERM:-dumb} != dumb && ! -v NO_COLOR ]]; then
          reset=$'\033[0m'
          bold=$'\033[1m'
          cyan=$'\033[36m'
          dim=$'\033[2m'
          yellow=$'\033[33m'
          green=$'\033[32m'
        fi

        printf '%s%snix-preview (%s)%s\n' "$bold" "$cyan" "$host" "$reset"
        printf '%sEvaluating versions without building...%s\n' "$dim" "$reset"

        candidate=$(nix eval \
          "$flake#nixosConfigurations.\"$host\".config" \
          --json --no-update-lock-file \
          --apply '
            config:
            let
              packages = config.environment.systemPackages ++ builtins.concatLists (
                map (user: user.home.packages) (builtins.attrValues (config.home-manager.users or {}))
              );
            in map (package:
              let storeName = builtins.unsafeDiscardStringContext (builtins.baseNameOf package.outPath);
              in builtins.parseDrvName (builtins.substring 33 (builtins.stringLength storeName) storeName)
            ) packages
          ')

        installed=$(nix-store --query --requisites "$current" | ${jq} -Rsc '
          split("\n") | map(select(length > 0) | split("/")[-1] | .[33:] |
            if test("-[^A-Za-z]") then capture("^(?<name>.*?)-(?<version>[^A-Za-z].*)$")
            else {name: ., version: ""} end)
        ')

        changes=$(printf '%s\n%s\n' "$installed" "$candidate" | ${jq} -sc '
          def versions:
            group_by(.name) | map({key: .[0].name, value: (map(.version) | unique)}) | from_entries;
          (.[0] | versions) as $current | (.[1] | versions) |
          [to_entries[] | ($current[.key] // []) as $old |
            select((.value - $old) | length > 0) |
            {name: .key, current: $old, candidate: .value}]
        ')

        count=$(${jq} 'length' <<< "$changes")
        absent=$(${jq} '[.[] | select(.current | length == 0)] | length' <<< "$changes")

        printf '\n'
        if (( count == 0 )); then
          printf '%sAll evaluated package versions already match the running system.%s\n' "$green" "$reset"
        else
          rows=$(${jq} -r '
            def display:
              if length == 0 then "new" else map(if . == "" then "-" else . end) | join(", ") end;
            .[] | [.name, (.current | display), (.candidate | display)] | @tsv
          ' <<< "$changes")

          name_width=7
          old_width=7
          new_width=9
          while IFS=$'\t' read -r name old new; do
            (( ''${#name} <= name_width )) || name_width=''${#name}
            (( ''${#old} <= old_width )) || old_width=''${#old}
            (( ''${#new} <= new_width )) || new_width=''${#new}
          done <<< "$rows"

          terminal_width=''${COLUMNS:-80}
          [[ $terminal_width =~ ^[1-9][0-9]*$ ]] || terminal_width=80

          if (( name_width + old_width + new_width + 7 <= terminal_width )); then
            printf '%s%-*s  %-*s     %s%s\n' "$dim" "$name_width" 'PACKAGE' "$old_width" 'CURRENT' 'CANDIDATE' "$reset"
            while IFS=$'\t' read -r name old new; do
              printf '%s%-*s%s  %s%s%*s%s  ->  %s%s%s\n' \
                "$bold" "$name_width" "$name" "$reset" \
                "$yellow" "$old" "$((old_width - ''${#old}))" "" "$reset" "$green" "$new" "$reset"
            done <<< "$rows"
          else
            while IFS=$'\t' read -r name old new; do
              printf '%s%s%s\n' "$bold" "$name" "$reset"
              printf '  current    %s%s%s\n' "$yellow" "$old" "$reset"
              printf '  candidate  %s%s%s\n\n' "$green" "$new" "$reset"
            done <<< "$rows"
          fi
          printf '\n%sPackages with version changes: %s (new on system: %s)%s\n' \
            "$bold" "$count" "$absent" "$reset"
        fi
      '';

      update-pkgs = pkgs.writers.writePython3Bin "update-pkgs" { } ''
        import base64
        import hashlib
        import json
        import os
        import pathlib
        import re
        import sys
        import urllib.parse
        import urllib.request


        def fetch_json(url):
            headers = {
                "User-Agent": "nixos-update-pkgs",
                "Accept": "application/vnd.github+json",
            }
            token = os.environ.get("GITHUB_TOKEN")
            if token:
                headers["Authorization"] = f"Bearer {token}"
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=30) as resp:
                return json.loads(resp.read().decode())


        def fetch_sri(url):
            req = urllib.request.Request(
                url, headers={"User-Agent": "nixos-update-pkgs"}
            )
            h = hashlib.sha256()
            with urllib.request.urlopen(req, timeout=180) as resp:
                while chunk := resp.read(1024 * 1024):
                    h.update(chunk)
            return "sha256-" + base64.b64encode(h.digest()).decode()


        def check_mhgu(apply):
            path = pathlib.Path("modules/gaming/mhgu-recomp.nix")
            txt = path.read_text()
            cur = re.search(r'version = "([^"]+)";', txt).group(1)
            api = "https://api.github.com/repos/morerokk/MHGURecomp"
            rel = fetch_json(f"{api}/releases/latest")
            latest = rel["tag_name"]
            if cur == latest:
                print(f"mhgu-recomp: up to date ({cur})")
                return
            print(f"mhgu-recomp: {cur} -> {latest}")
            if apply:
                url = (
                    "https://github.com/morerokk/MHGURecomp/releases/download/"
                    f"{latest}/Linux-MHGURecomp.{latest}.tar.gz"
                )
                print(f"  hashing {url} ...")
                sri = fetch_sri(url)
                txt = re.sub(
                    r'version = "[^"]+";', f'version = "{latest}";', txt, count=1
                )
                txt = re.sub(
                    r'hash = "sha256-[^"]+";', f'hash = "{sri}";', txt, count=1
                )
                path.write_text(txt)
                print(f"  updated {path} ({latest}, {sri})")


        def check_dpdfnet():
            path = pathlib.Path("modules/desktop/sound/dpdfnet-ladspa.nix")
            txt = path.read_text()
            cur = re.search(r'rev = "([0-9a-f]{40})";', txt).group(1)
            api = "https://api.github.com/repos/biglinux/dpdfnet-ladspa"
            commits = fetch_json(f"{api}/commits?per_page=1")
            latest = commits[0]["sha"]
            if cur == latest:
                print(f"dpdfnet-ladspa: up to date ({cur[:8]})")
            else:
                date = commits[0]["commit"]["committer"]["date"][:10]
                print(
                    f"dpdfnet-ladspa: {cur[:8]} -> {latest[:8]} ({date}) "
                    "[update rev + cargoHash manually]"
                )


        def check_greasemonkey(apply):
            path = pathlib.Path("modules/desktop/qutebrowser-greasemonkey.json")
            scripts = json.loads(path.read_text())
            changed = False
            for name, info in sorted(scripts.items()):
                cur = info["rev"]
                if info["type"] == "github":
                    repo = info["repo"]
                    qpath = urllib.parse.quote(info["path"])
                    api = f"https://api.github.com/repos/{repo}/commits"
                    commits = fetch_json(f"{api}?path={qpath}&per_page=1")
                    latest = commits[0]["sha"]
                    raw = "https://raw.githubusercontent.com"
                    url = f"{raw}/{repo}/{latest}/{qpath}"
                elif info["type"] == "gist":
                    gist = info["gist"]
                    data = fetch_json(f"https://api.github.com/gists/{gist}")
                    latest = data["history"][0]["version"]
                    url = data["files"][info["file"]]["raw_url"]
                else:
                    print(f"greasemonkey/{name}: unknown type {info['type']}")
                    continue

                if cur == latest:
                    print(f"greasemonkey/{name}: up to date ({cur[:8]})")
                    continue

                print(f"greasemonkey/{name}: {cur[:8]} -> {latest[:8]}")
                if apply:
                    sri = fetch_sri(url)
                    info["rev"] = latest
                    info["url"] = url
                    info["hash"] = sri
                    changed = True
                    print(f"  updated ({latest[:8]}, {sri})")

            if changed:
                out = json.dumps(scripts, indent=2, sort_keys=True) + "\n"
                path.write_text(out)
                print(f"Wrote {path}")


        all_targets = {
            "mhgu-recomp",
            "dpdfnet-ladspa",
            "qutebrowser-greasemonkey",
        }
        apply = "--apply" in sys.argv or "-a" in sys.argv
        args = [a for a in sys.argv[1:] if a not in ("--apply", "-a")]
        if "-h" in args or "--help" in args:
            names = "|".join(sorted(all_targets))
            print(f"Usage: update-pkgs [--apply] [{names}]")
            sys.exit(0)

        targets = set(args) if args else all_targets
        if "mhgu-recomp" in targets:
            check_mhgu(apply)
        if "dpdfnet-ladspa" in targets:
            check_dpdfnet()
        if "qutebrowser-greasemonkey" in targets:
            check_greasemonkey(apply)
      '';
    in
    {
      packages = {
        inherit nix-preview update-pkgs;
      };
      apps = {
        nix-preview = {
          type = "app";
          program = lib.getExe nix-preview;
          meta.description = "Preview NixOS + Home Manager package version changes without building";
        };
        update-pkgs = {
          type = "app";
          program = lib.getExe update-pkgs;
          meta.description = "Check and update custom perSystem packages against upstream releases";
        };
      };
    };
}
