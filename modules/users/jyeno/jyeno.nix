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
              # desktop-qutebrowser
              desktop-easyeffects
              desktop-ghostty
              emu-switch
              gaming-mhgu-recomp
            ]
            ++ [
              (self.lib.mkHomePersistence {
                directories = [
                  ".config/vesktop"
                  ".config/r2modman"
                  ".config/r2modmanPlus-local"
                  ".cache/lm-studio"
                  ".local/share/materialgram"
                ];
                files = [
                  ".Passwords.kdbx"
                ];
              })
            ];

          home.pointerCursor.enable = true;

          home.packages = with pkgs; [
            age
            spotdl

            keepassxc
            pavucontrol
            lmstudio
            r2modman
            vesktop
            materialgram
            mumble
            ffmpeg
            libopus
          ];
        };
    }
  ];
}
