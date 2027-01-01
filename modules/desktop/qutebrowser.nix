{ self, ... }:
{
  flake.modules.homeManager.desktop-qutebrowser =
    {
      config,
      pkgs,
      lib,
      osConfig ? { },
      ...
    }:
    let
      glanceEnabled = osConfig.services.glance.enable or false;
      greasemonkeyLock = builtins.fromJSON (builtins.readFile ./qutebrowser-greasemonkey.json);
      greasemonkeyScripts = lib.mapAttrsToList (
        name:
        { url, hash, ... }:
        pkgs.fetchurl {
          name = "${name}.user.js";
          inherit url hash;
        }
      ) (lib.filterAttrs (_: s: s.enabled or true) greasemonkeyLock);
      mpv = lib.getExe pkgs.mpv;
      xdgOpen = lib.getExe' pkgs.xdg-utils "xdg-open";
      ghostty = lib.getExe pkgs.ghostty;
      nvim = lib.getExe (
        if config.programs.nvf.enable or false then config.programs.nvf.finalPackage else pkgs.neovim
      );
      # qutePass = "spawn --userscript qute-pass --dmenu-invocation '${lib.getExe pkgs.fuzzel} -d'";
    in
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [
            ".config/qutebrowser"
            ".local/share/qutebrowser"
          ];
        })
      ];

      programs.qutebrowser = {
        enable = true;
        package = self.lib.mkSandboxedGui pkgs (
          { sloth, ... }:
          {
            app.package = pkgs.qutebrowser;
            flatpak.appId = "org.qutebrowser.qutebrowser";
            dbus.policies."org.mpris.MediaPlayer2.chromium.*" = "own";
            bubblewrap = {
              env = {
                QT_QPA_PLATFORM = "wayland";
                GTK_USE_PORTAL = "1";
              };
              bind = {
                rw = [
                  (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/qutebrowser"))
                  (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/qutebrowser"))
                  (sloth.mkdir sloth.xdgDownloadDir)
                ];
                ro = [
                  (sloth.concat' sloth.xdgConfigHome "/mpv")
                  (sloth.concat' sloth.xdgConfigHome "/ghostty")
                ];
              };
            };
          }
        );
        loadAutoconfig = false;
        # Refresh lockfile with: nix run .#update-pkgs -- --apply qutebrowser-greasemonkey
        greasemonkey = greasemonkeyScripts;
        searchEngines = rec {
          duckduckgo = "https://duckduckgo.com/?q={}";
          google = "https://google.com/search?hl=en&q={}";
          np = "https://search.nixos.org/packages?query={}";
          no = "https://search.nixos.org/options?query={}";
          nw = "https://wiki.nixos.org/w/index.php?search={}";
          aw = "https://wiki.archlinux.org/index.php?search={}";
          gh = "https://github.com/search?q={}";
          yt = "https://www.youtube.com/results?search_query={}";
          sx = "https://find.xenorio.xyz/search?q={}";
          ddg = duckduckgo;
          g = google;
          DEFAULT = google;
        };
        keyBindings = {
          normal = {
            "<Ctrl-v>" = "spawn --detach ${mpv} {url}";
            ",m" = "hint links spawn --detach ${mpv} {hint-url}";
            # Disabled while running inside NixPak without an active password-store repo
            # ",p" = qutePass;
            # ",P" = "${qutePass} --password-only";
            # ",U" = "${qutePass} --username-only";
            ",d" = "config-cycle colors.webpage.darkmode.enabled true false";
            ",l" = ''config-cycle spellcheck.languages ["en-GB"] ["en-US"]'';
            "eu" = "edit-url";
            "gp" = "tab-pin";
            "gC" = "tab-clone";
            "tt" = "tab-give";
            "xb" = "config-cycle statusbar.show always never";
            "xt" = "config-cycle tabs.show always never";
            "<F1>" = lib.concatStringsSep " ;; " [
              "config-cycle tabs.show never always"
              "config-cycle statusbar.show in-mode always"
              "config-cycle scrolling.bar never always"
            ];
          };
          prompt = {
            "<Ctrl-y>" = "prompt-yes";
          };
        };
        perDomainSettings = {
          "zoom.us" = {
            content = {
              autoplay = true;
              media.audio_capture = true;
              media.video_capture = true;
            };
          };
          # Sites with good native dark themes via preferred_color_scheme = "dark"
          "github.com".colors.webpage.darkmode.enabled = false;
          "youtube.com".colors.webpage.darkmode.enabled = false;
          "twitch.tv".colors.webpage.darkmode.enabled = false;
          "reddit.com".colors.webpage.darkmode.enabled = false;
          "discord.com".colors.webpage.darkmode.enabled = false;
        };
        settings = {
          auto_save.session = true;
          session.lazy_restore = true;
          confirm_quit = [ "downloads" ];
          new_instance_open_target = "window";

          qt = {
            highdpi = true;
            args = [
              "enable-gpu-rasterization"
              "ignore-gpu-blocklist"
              "enable-zero-copy"
            ];
          };

          url = rec {
            default_page = if glanceEnabled then "http://127.0.0.1:8080" else "https://start.duckduckgo.com";
            start_pages = [ default_page ];
          };

          completion = {
            shrink = true;
            height = "30%";
          };

          scrolling.smooth = true;

          downloads = {
            position = "bottom";
            remove_finished = 5000;
            location = {
              directory = "~/Downloads";
              prompt = false;
            };
            open_dispatcher = "${xdgOpen} {}";
          };

          # Blocking terminal editor so Ctrl-E / edit-url reads edits back cleanly
          editor.command = [
            ghostty
            "-e"
            nvim
            "{file}"
          ];

          colors.webpage = {
            preferred_color_scheme = "dark";
            darkmode = {
              enabled = true;
              algorithm = "lightness-cielab";
              policy.images = "never";
            };
          };

          content = {
            autoplay = true;
            pdfjs = true;
            geolocation = false;
            hyperlink_auditing = false;
            notifications.enabled = false;
            cookies.accept = "no-3rdparty";
            headers.do_not_track = true;
            javascript.clipboard = "access-paste";
            tls.certificate_errors = "ask-block-thirdparty";
            webrtc_ip_handling_policy = "default-public-interface-only";
            blocking = {
              enabled = true;
              method = "both";
              adblock.lists = [
                "https://easylist.to/easylist/easylist.txt"
                "https://easylist.to/easylist/easyprivacy.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/legacy.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-general.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2020.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2021.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2022.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2023.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2024.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2025.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/filters-2026.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/badware.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/privacy.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/annoyances.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/annoyances-cookies.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/annoyances-others.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/badlists.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/quick-fixes.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/resource-abuse.txt"
                "https://github.com/uBlockOrigin/uAssets/raw/master/filters/unbreak.txt"
              ];
            };
          };

          tabs = {
            show = "multiple";
            position = "left";
            width = "15%";
            mousewheel_switching = false;
            pinned.frozen = true;
            undo_stack_size = 50;
            select_on_remove = "prev";
            indicator.width = 0;
            title.format = "{audio}{index}: {current_title}";
          };
        };

        # Home Manager flattens nested attrsets in `settings` into dotted keys,
        # which breaks dict-typed qutebrowser options like `tabs.padding`
        extraConfig = ''
          c.tabs.padding = {
            "bottom": 10,
            "left": 10,
            "right": 10,
            "top": 10,
          }
        '';
      };
    };
}
