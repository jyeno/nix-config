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
      fzf = {
        enable = true;
        defaultCommand = "fd --type f --hidden --follow --exclude .git";
        fileWidget.command = "fd --type f --hidden --follow --exclude .git";
        changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
      };
      fd.enable = true;
      direnv = {
        enable = true;
        silent = true;
        nix-direnv.enable = true;
      };
    };
  };
}
