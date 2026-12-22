{ self, ... }:
{
  flake.modules.nixos.cli-tools =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        git
        neovim
        tmux
        gnumake
        curl
        libnotify
      ];
      environment.variables.EDITOR = "nvim";

      programs.mtr.enable = true;

      programs.gnupg.agent = {
        enable = true;
        enableSSHSupport = false;
      };

      console.useXkbConfig = true;
    };

  flake.modules.homeManager.cli-tools = {
    imports = [
      (self.lib.mkHomePersistence {
        directories = [
          ".nixos"
          (self.lib.privateDir ".local/share/direnv")
        ];
      })
    ];

    programs = {
      aria2.enable = true;
      bat.enable = true;
      fzf.enable = true;
      fd.enable = true;
      home-manager.enable = true;
      direnv = {
        enable = true;
        silent = true;
        nix-direnv.enable = true;
      };
    };
  };
}
