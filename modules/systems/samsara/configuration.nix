{ inputs, self, ... }:
let
  nodPkgs = import inputs.nix-on-droid.inputs.nixpkgs {
    system = "aarch64-linux";
    config.allowUnfree = true;
  };
in
{
  # Android smartphone (Realme 9i):
  #   1. Base terminal/proot runtime (stays on nix-on-droid's pinned nixpkgs):
  #        nix-on-droid switch --flake .#samsara
  #   2. User CLI environment & dotfiles (tracks repo's nixos-unstable):
  #        home-manager switch --flake .#samsara
  flake = {
    nixOnDroidConfigurations = self.lib.mkNixOnDroid "samsara";
    homeConfigurations = self.lib.mkHomeManager "aarch64-linux" "samsara";

    modules = {
      nixOnDroid.samsara =
        { pkgs, ... }:
        {
          imports = [ self.modules.nixOnDroid.stylix-jyeno ];

          # Keep extra packages in homeConfigurations.samsara so nix-on-droid-path
          # never collides with home-manager-path inside ~/.nix-profile.
          environment.etcBackupExtension = ".bak";

          # Use Fish 3.7 (C++) from nix-on-droid 24.05; Fish 4.x (Rust) hangs under proot on Android
          user.shell = "${pkgs.fish}/bin/fish";

          nix.extraOptions = ''
            experimental-features = nix-command flakes
          '';
          time.timeZone = "America/Bahia";

          system.stateVersion = "24.05";
        };

      homeManager.samsara =
        { lib, pkgs, ... }:
        {
          imports = with self.modules.homeManager; [
            jyeno
            stylix-jyeno
            cli-ai
            cli-ssh
            cli-gpg
          ];

          home = {
            username = "nix-on-droid";
            homeDirectory = "/data/data/com.termux.nix/files/home";
            packages = [ pkgs.curl ];
            file.".ssh/id_ed25519.pub".text = builtins.readFile ../../../extras/pubkeys/id_jyeno.pub;
          };

          # Pin Fish + plugins to Fish 3.7.0 (matches user.shell and avoids Fish 4 proot hang & autopair errors)
          programs.fish = {
            package = nodPkgs.fish;
            # HM unstable's completion generator calls `status get-file`, which requires Fish 4.0+
            generateCompletions = false;
            plugins = with nodPkgs.fishPlugins; [
              {
                name = "done";
                inherit (done) src;
              }
              {
                name = "fish-fzf";
                inherit (fzf-fish) src;
              }
              {
                name = "puffer";
                inherit (puffer) src;
              }
              {
                name = "autopair";
                inherit (autopair) src;
              }
              {
                name = "colored-man-pages";
                inherit (colored-man-pages) src;
              }
              {
                name = "z";
                inherit (z) src;
              }
            ];
          };

          # No systemd user session, D-Bus, or desktop GUI under Nix-on-Droid proot
          systemd.user.startServices = false;
          services.ssh-agent.enable = false;
          services.gpg-agent.pinentry.package = pkgs.pinentry-curses;
          dconf.enable = lib.mkForce false;
          programs.ssh.settings.nirvana.User = "jyeno";

          # Opt into CLI Stylix targets only so GUI targets (eog/kde/gtk/dconf) never leak onto Android
          stylix = {
            autoEnable = false;
            targets = {
              bat.enable = true;
              fish.enable = true;
              fzf.enable = true;
              nvf.enable = true;
              starship.enable = true;
              tmux.enable = true;
            };
          };
        };
    };
  };
}
