{ self, ... }:
{
  # Android smartphone (Realme 9i):
  #   1. Base terminal/proot runtime (stays on nix-on-droid's pinned nixpkgs):
  #        nix-on-droid switch --flake .#samsara
  #   2. User CLI environment & dotfiles (tracks repo's nixos-unstable):
  #        home-manager switch --flake .#samsara
  flake.nixOnDroidConfigurations = self.lib.mkNixOnDroid "samsara";
  flake.homeConfigurations = self.lib.mkHomeManager "aarch64-linux" "samsara";

  flake.modules.nixOnDroid.samsara =
    { pkgs, ... }:
    {
      imports = [ self.modules.nixOnDroid.stylix-jyeno ];

      environment = {
        packages = with pkgs; [
          neovim
          git
          curl
        ];
        etcBackupExtension = ".bak";
      };

      user.shell = "${pkgs.fish}/bin/fish";

      nix.extraOptions = ''
        experimental-features = nix-command flakes pipe-operators
      '';
      time.timeZone = "America/Bahia";

      system.stateVersion = "24.05";
    };

  flake.modules.homeManager.samsara =
    { lib, ... }:
    {
      imports = with self.modules.homeManager; [
        jyeno
        stylix-jyeno
        cli-ai
        cli-ssh
        cli-gpg
      ];

      home = {
        username = lib.mkForce "nix-on-droid";
        homeDirectory = "/data/data/com.termux.nix/files/home";
        file.".ssh/id_ed25519.pub".text = builtins.readFile ../../../extras/pubkeys/id_jyeno.pub;
      };

      # No systemd user session or desktop GUI under Nix-on-Droid proot
      systemd.user.startServices = lib.mkForce false;
      services.ssh-agent.enable = lib.mkForce false;
      programs.ssh.settings.nirvana.User = lib.mkForce "jyeno";
      stylix.targets = {
        kde.enable = false;
        gtk.enable = false;
        fontconfig.enable = false;
        font-packages.enable = false;
      };
    };
}
