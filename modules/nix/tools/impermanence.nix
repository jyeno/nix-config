{ inputs, self, ... }:
{
  # Modules to help you handle persistent state on systems with ephemeral root storage
  # https://github.com/nix-community/impermanence
  flake-file.inputs.impermanence = {
    url = "github:nix-community/impermanence";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # convenience functions to set persistence settings only if impermanence module was imported
  flake.lib = {
    mkIfPersistence =
      config: settings:
      if config ? home then
        (if config.home ? persistence then settings else { })
      else
        (if config.environment ? persistence then settings else { });

    mkHomePersistence =
      {
        directories ? [ ],
        files ? [ ],
      }:
      { config, ... }:
      {
        home = self.lib.mkIfPersistence config {
          persistence."${config.systemConstants.persistDir}" = {
            inherit directories files;
          };
        };
      };

    privateDir = directory: {
      inherit directory;
      mode = "0700";
    };
  };

  flake.modules.nixos.impermanence =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.systemConstants) persistDir;
      persistDiff = pkgs.writers.writePython3Bin "persist-diff" { flakeIgnore = [ "E501" ]; } ''
        import argparse
        import os
        import sys
        from collections import defaultdict
        from pathlib import Path

        XDG_GROUP_ROOTS = {
            (".config",),
            (".local", "share"),
            (".local", "state"),
            (".local", "bin"),
            (".cache",),
        }

        SYSTEM_EXCLUDES = {
            "/home",
            "/tmp",
            "/var/tmp",
            "/var/cache",
            "/var/lib/systemd/timers",
        }


        def fmt_size(num: float) -> str:
            for unit in ("B", "KiB", "MiB", "GiB"):
                if num < 1024 or unit == "GiB":
                    return f"{num:.1f} {unit}" if unit != "B" else f"{int(num)} B"
                num /= 1024
            return f"{num:.1f} GiB"


        def group_key(rel: Path, target: Path, is_home: bool) -> str:
            parts = rel.parts
            if len(parts) == 1:
                return f"/{parts[0]}" if target == Path("/") else parts[0]
            if is_home:
                for prefix in XDG_GROUP_ROOTS:
                    n = len(prefix)
                    if len(parts) > n and parts[:n] == prefix:
                        return str(Path(*parts[: n + 1]))
                return parts[0]
            if target == Path("/"):
                depth = min(3, len(parts) - 1)
                return "/" + str(Path(*parts[:depth]))
            return parts[0]


        def main() -> int:
            parser = argparse.ArgumentParser(
                prog="persist-diff",
                description="List ephemeral files on the tmpfs root that will not survive a reboot.",
                formatter_class=argparse.RawDescriptionHelpFormatter,
                epilog=(
                    "Examples:\n"
                    "  persist-diff                 Group ephemeral files under $HOME (skipping ~/.cache)\n"
                    "  persist-diff -f              List every individual ephemeral file under $HOME\n"
                    "  persist-diff -a              Include caches (~/.cache, /var/cache, /tmp)\n"
                    "  persist-diff ~/.config       Scan a specific directory\n"
                    "  sudo persist-diff -s         Scan / system-wide"
                ),
            )
            parser.add_argument(
                "path",
                nargs="?",
                help="Directory to scan (default: $HOME, or / with --system)",
            )
            parser.add_argument(
                "-s",
                "--system",
                action="store_true",
                help="Scan / instead of $HOME (run with sudo for full visibility)",
            )
            parser.add_argument(
                "-f",
                "--files",
                action="store_true",
                help="List individual files instead of grouping by directory",
            )
            parser.add_argument(
                "-a",
                "--all",
                action="store_true",
                help="Include caches (~/.cache, /var/cache, /tmp, /var/tmp)",
            )
            parser.add_argument(
                "--symlinks",
                action="store_true",
                help="Include non-/nix/store symlinks",
            )
            args = parser.parse_args()

            root_dev = os.lstat("/").st_dev
            if args.path:
                target = Path(args.path).expanduser().resolve()
                is_home = target == Path.home().resolve()
            elif args.system:
                target = Path("/")
                is_home = False
            else:
                target = Path.home().resolve()
                is_home = True

            if not target.exists():
                print(f"persist-diff: path not found: {target}", file=sys.stderr)
                return 1

            if os.lstat(target).st_dev != root_dev:
                print(f"{target} is already on a persistent filesystem (not on /).")
                return 0

            excludes: set[str] = set()
            if not args.all:
                if is_home:
                    excludes.add(str(target / ".cache"))
                    excludes.add(str(target / ".local/share/Trash"))
                elif args.system:
                    excludes.update(SYSTEM_EXCLUDES)

            files: list[tuple[Path, int]] = []
            skipped_perm = 0
            stack = [target]

            while stack:
                current = stack.pop()
                try:
                    entries = list(os.scandir(current))
                except PermissionError:
                    skipped_perm += 1
                    continue
                except FileNotFoundError:
                    continue

                for entry in entries:
                    if entry.path in excludes:
                        continue
                    try:
                        st = entry.stat(follow_symlinks=False)
                    except (PermissionError, FileNotFoundError):
                        continue

                    # Skip any mountpoint (persisted dirs/files, /nix, /persist, /proc, /sys, etc.)
                    if st.st_dev != root_dev:
                        continue

                    if entry.is_dir(follow_symlinks=False):
                        stack.append(Path(entry.path))
                    elif entry.is_symlink():
                        if not args.symlinks:
                            continue
                        try:
                            link_target = os.readlink(entry.path)
                        except OSError:
                            continue
                        if link_target.startswith(("/nix/store/", "/etc/static/")):
                            continue
                        files.append((Path(entry.path), 0))
                    elif entry.is_file(follow_symlinks=False):
                        files.append((Path(entry.path), st.st_size))

            if not files:
                print(f"No ephemeral files found under {target}.")
            elif args.files:
                for path, size in sorted(files):
                    rel = path.relative_to(target) if is_home else path
                    print(f"{fmt_size(size):>10}  {rel}")
            else:
                groups: dict[str, list[int]] = defaultdict(lambda: [0, 0])
                for path, size in files:
                    rel = path.relative_to(target)
                    key = group_key(rel, target, is_home)
                    groups[key][0] += 1
                    groups[key][1] += size

                for key, (count, size) in sorted(groups.items()):
                    label = "file " if count == 1 else "files"
                    print(f"{count:>5} {label}  {fmt_size(size):>10}  {key}")

            if skipped_perm:
                hint = " (re-run with sudo for full scan)" if os.geteuid() != 0 else ""
                print(
                    f"\nSkipped {skipped_perm} unreadable director{'y' if skipped_perm == 1 else 'ies'}{hint}.",
                    file=sys.stderr,
                )
            return 0


        if __name__ == "__main__":
            sys.exit(main())
      '';
    in
    {
      imports = [
        inputs.impermanence.nixosModules.impermanence
      ];

      environment.systemPackages = [ persistDiff ];

      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [ ".cache/nix" ];
        })
        {
          # Age out unpersisted ~/.cache files on tmpfs roots without touching persisted bind mounts
          systemd.user.tmpfiles.rules = [ "e %h/.cache - - - 7d" ];
        }
      ];

      environment.persistence."${persistDir}" = {
        hideMounts = true;
        directories = [
          "/etc/ssh/"
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          "/var/lib/AccountsService"
        ]
        ++ lib.optionals config.networking.networkmanager.enable [
          "/etc/NetworkManager/system-connections"
        ]
        ++ lib.optionals config.services.tailscale.enable [
          "/var/lib/tailscale"
        ]
        ++ lib.optionals config.networking.wireless.iwd.enable [
          "/var/lib/iwd"
        ]
        ++ lib.optionals config.hardware.bluetooth.enable [
          "/var/lib/bluetooth"
        ]
        ++ lib.optionals config.virtualisation.libvirtd.enable [
          "/var/lib/libvirt"
        ];
        files = [
          "/etc/machine-id"
          "/etc/adjtime"
        ];
      };

      programs.fuse.userAllowOther = true;

      system.activationScripts.persistent-dirs.text =
        let
          mkHomePersist =
            user:
            lib.optionalString user.createHome ''
              mkdir -p ${persistDir}/${user.home}
              chown ${user.name}:${user.group} ${persistDir}/${user.home}
              chmod ${user.homeMode} ${persistDir}/${user.home}
            '';
          users = lib.attrValues config.users.users;
        in
        lib.concatLines (map mkHomePersist users);
    };
}
