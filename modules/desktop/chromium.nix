{ self, ... }:
let
  crxUrl =
    id:
    "https://clients2.google.com/service/update2/crx?response=redirect&acceptformat=crx2,crx3&prodversion=134.0&x=id%3D${id}%26installsource%3Dondemand%26uc";
in
{
  perSystem =
    { pkgs, lib, ... }:
    let
      updater = pkgs.writers.writePython3Bin "update-chromium-extensions" { } ''
        import base64
        import hashlib
        import io
        import json
        import pathlib
        import sys
        import urllib.request
        import zipfile

        lock_path = pathlib.Path(
            sys.argv[1] if len(sys.argv) > 1 else "modules/desktop/chromium-extensions.json"
        )
        exts = json.loads(lock_path.read_text())

        for name, info in sorted(exts.items()):
            ext_id = info["id"]
            url = (
                "https://clients2.google.com/service/update2/crx"
                "?response=redirect&acceptformat=crx2,crx3&prodversion=134.0"
                f"&x=id%3D{ext_id}%26installsource%3Dondemand%26uc"
            )
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = resp.read()
            idx = data.find(b"PK\x03\x04")
            if idx == -1:
                raise RuntimeError(f"{name} ({ext_id}): empty or non-CRX response")
            with zipfile.ZipFile(io.BytesIO(data[idx:])) as zf:
                manifest = json.loads(zf.read("manifest.json").decode("utf-8-sig"))
                version = manifest["version"]
            sri = "sha256-" + base64.b64encode(hashlib.sha256(data).digest()).decode()
            exts[name] = {"id": ext_id, "version": version, "hash": sri}
            print(f"{name}: {version} ({sri})")

        lock_path.write_text(json.dumps(exts, indent=2, sort_keys=True) + "\n")
      '';
    in
    {
      apps.update-chromium-extensions = {
        type = "app";
        program = lib.getExe updater;
        meta.description = "Update Chromium CRX versions and SRI hashes in modules/desktop/chromium-extensions.json";
      };
    };

  flake.modules.nixos.desktop-chromium =
    { config, ... }:
    let
      glanceEnabled = config.services.glance.enable or false;
      defaultPage = if glanceEnabled then "http://127.0.0.1:8080" else "https://start.duckduckgo.com";
    in
    {
      home-manager.sharedModules = [
        self.modules.homeManager.desktop-chromium
      ];

      programs.chromium = {
        enable = true;
        homepageLocation = defaultPage;
        defaultSearchProviderEnabled = true;
        defaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
        extraOpts = {
          RestoreOnStartup = 1;
          HomepageIsNewTabPage = false;
          NewTabPageLocation = defaultPage;
          ShowHomeButton = true;
          BookmarkBarEnabled = false;

          PasswordManagerEnabled = false;
          SafeBrowsingProtectionLevel = 2;
          BlockThirdPartyCookies = true;
          AutofillAddressEnabled = false;
          AutofillCreditCardEnabled = false;
          SyncDisabled = true;
          MetricsReportingEnabled = false;
          SearchSuggestEnabled = false;
          SpellCheckServiceEnabled = false;
          TranslateEnabled = false;
          NetworkPredictionOptions = 2;
          WebRtcLocalIpsAllowedUrls = [ ];

          ClearBrowsingDataOnExitList = [
            # "browsing_history"
            "download_history"
            # "cookies_and_other_site_data"
            "cached_images_and_files"
            "password_signin"
            "autofill"
          ];

          DefaultSearchProviderName = "DuckDuckGo";

          SiteSearchSettings = [
            {
              name = "Nix Packages";
              shortcut = "np";
              url = "https://search.nixos.org/packages?query={searchTerms}";
            }
            {
              name = "Nixos Wiki";
              shortcut = "nw";
              url = "https://wiki.nixos.org/w/index.php?search={searchTerms}";
            }
            {
              name = "Nix Options";
              shortcut = "no";
              url = "https://search.nixos.org/options?query={searchTerms}";
            }
          ];
        };
      };
    };

  flake.modules.homeManager.desktop-chromium =
    { pkgs, lib, ... }:
    let
      extensionsLock = builtins.fromJSON (builtins.readFile ./chromium-extensions.json);
      fetchCrx =
        name:
        {
          id,
          version,
          hash,
        }:
        {
          inherit id version;
          crxPath = pkgs.fetchurl {
            name = "${name}-${version}.crx";
            url = crxUrl id;
            inherit hash;
          };
        };

      # Preserve `.override` so Home Manager's `programs.chromium` can apply
      # `commandLineArgs` to the inner Chromium derivation before sandboxing.
      mkSandboxedChromium =
        chromiumPkg:
        (self.lib.mkSandboxedGui pkgs (
          { sloth, ... }:
          {
            app.package = chromiumPkg;
            flatpak = {
              appId = "org.chromium.Chromium";
              desktopFile = "chromium-browser.desktop";
            };
            dbus.policies = {
              "org.mpris.MediaPlayer2.chromium.*" = "own";
              "org.freedesktop.NetworkManager" = "talk";
            };
            bubblewrap = {
              env = {
                NIXOS_OZONE_WL = "1";
                GTK_USE_PORTAL = "1";
              };
              bind = {
                rw = [
                  (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/chromium"))
                  (sloth.mkdir sloth.xdgDownloadDir)
                ];
                ro = [
                  "/etc/chromium"
                ];
              };
            };
          }
        ))
        // {
          override = lib.mirrorFunctionArgs chromiumPkg.override (
            args: mkSandboxedChromium (chromiumPkg.override args)
          );
        };
    in
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [ ".config/chromium" ];
        })
      ];

      programs.chromium = {
        enable = true;
        package = mkSandboxedChromium pkgs.ungoogled-chromium;
        commandLineArgs = [
          "--enable-features=AcceleratedVideoEncoder,WebUIDarkMode,AcceleratedVideoDecodeLinuxZeroCopyGL,AcceleratedVideoDecodeLinuxGL,VaapiIgnoreDriverChecks,webgpu,webgl2,rasterization,video_encode,video_decode,webgl,gpu_compositing,2d_canvas"
          "--ignore-gpu-blocklist"
          "--enable-zero-copy"
          "--force-dark-mode"
        ];
        # Refresh lockfile with: nix run .#update-chromium-extensions
        extensions = lib.mapAttrsToList fetchCrx extensionsLock;
      };
    };
}
