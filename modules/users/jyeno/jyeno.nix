{
  self,
  lib,
  ...
}:
{
  flake.homeConfigurations = self.lib.mkHomeManager "x86_64-linux" "jyeno";

  flake.modules = lib.mkMerge [
    (self.lib.factory.user "jyeno" true)
    {
      nixos.jyeno = {
        users.users.jyeno = {
          openssh.authorizedKeys.keys = [
            (builtins.readFile ../../../extras/pubkeys/id_jyeno.pub)
          ];
        };
      };

      nixos.jyeno-desktop = {
        imports = [
          self.modules.nixos.jyeno
        ];

        home-manager.users.jyeno.imports = [
          self.modules.homeManager.jyeno-desktop
        ];
      };

      homeManager.jyeno =
        { pkgs, ... }:
        {
          imports = with self.modules.homeManager; [
            system-cli

            cli-fish
            cli-tmux
            cli-git
            cli-nvf
          ];

          home.packages = with pkgs; [
            zip
            xz
            p7zip
            strace
            nix-output-monitor
            zmx
          ];

          programs = {
            git.settings.user = {
              name = "Jean Lima Andrade";
              email = "jeno.andrade@gmail.com";
            };
            jujutsu.settings.user = {
              name = "Jean Lima Andrade";
              email = "jeno.andrade@gmail.com";
            };
          };
        };

      homeManager.jyeno-desktop =
        { pkgs, ... }:
        {
          imports =
            with self.modules.homeManager;
            [
              cli-ai
              cli-pass
              cli-players
              cli-mpd
              cli-concord
              cli-gpg
              jyeno-ssh
              cli-neomutt
              cli-newsboat

              desktop-general
              desktop-firefox
              # desktop-chromium
              desktop-qutebrowser
              desktop-easyeffects
              desktop-ghostty
              emu-switch
              gaming-mhgu-recomp
            ]
            ++ [
              (self.lib.mkHomePersistence {
                directories = [
                  ".config/vesktop"
                  # ".config/r2modman"
                  # ".config/r2modmanPlus-local"
                  # ".cache/lm-studio"
                  # ".lmstudio"
                  ".local/share/materialgram"
                ];
                files = [
                  ".Passwords.kdbx"
                ];
              })
            ];

          home.pointerCursor.enable = true;

          home.packages =
            with pkgs;
            [
              age
              spotdl

              keepassxc
              pavucontrol
              mumble
              ffmpeg
              libopus
            ]
            ++ [
              (self.lib.mkSandboxedGui pkgs (
                { sloth, ... }:
                {
                  app.package = pkgs.vesktop;
                  flatpak = {
                    appId = "dev.vencord.Vesktop";
                    desktopFile = "vesktop.desktop";
                  };
                  dbus.policies = {
                    "org.freedesktop.StatusNotifierItem.*" = "own";
                    "com.canonical.AppMenu.Registrar" = "talk";
                    "org.mpris.MediaPlayer2.Player" = "talk";
                  };
                  bubblewrap = {
                    env.NIXOS_OZONE_WL = "1";
                    bind.rw = [
                      (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/vesktop"))
                      (sloth.mkdir sloth.xdgDownloadDir)
                    ];
                  };
                }
              ))
              (self.lib.mkSandboxedGui pkgs (
                { sloth, ... }:
                {
                  app.package = pkgs.materialgram;
                  flatpak.appId = "io.github.kukuruzka165.materialgram";
                  dbus.policies."org.freedesktop.StatusNotifierItem.*" = "own";
                  bubblewrap.bind.rw = [
                    (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/materialgram"))
                    (sloth.mkdir sloth.xdgDownloadDir)
                  ];
                }
              ))
              # (self.lib.mkSandboxedGui pkgs (
              #   { sloth, ... }:
              #   {
              #     app.package = pkgs.lmstudio;
              #     app.extraEntrypoints = [ "/bin/lms" ];
              #     flatpak.appId = "ai.elementlabs.lmstudio";
              #     bubblewrap = {
              #       env.NIXOS_OZONE_WL = "1";
              #       bind = {
              #         rw = [
              #           (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/lm-studio"))
              #           (sloth.mkdir (sloth.concat' sloth.homeDir "/.lmstudio"))
              #         ];
              #         dev = [
              #           "/dev/kfd"
              #         ];
              #       };
              #     };
              #   }
              # ))
              # (self.lib.mkSandboxedGui pkgs (
              #   { sloth, ... }:
              #   {
              #     app.package = pkgs.r2modman;
              #     flatpak = {
              #       appId = "ebkr.r2modman";
              #       desktopFile = "r2modman.desktop";
              #     };
              #     bubblewrap = {
              #       env.NIXOS_OZONE_WL = "1";
              #       bind.rw = [
              #         (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/r2modman"))
              #         (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/r2modmanPlus-local"))
              #         (sloth.concat' sloth.xdgDataHome "/Steam")
              #         (sloth.concat' sloth.homeDir "/.steam")
              #         (sloth.concat' sloth.homeDir "/games")
              #       ];
              #     };
              #   }
              # ))
            ];
        };
    }
  ];
}
