{
  # default settings needed for all nixosConfigurations
  flake-file.inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  flake.modules.nixos.system-minimal =
    { config, lib, ... }:
    {
      nixpkgs.config.allowUnfree = true;
      boot.zfs.forceImportRoot = false;
      system.stateVersion = "25.05";

      users.mutableUsers = false;

      services.journald.settings.Journal = {
        SystemMaxUse = lib.mkDefault "200M";
        MaxRetentionSec = lib.mkDefault "2week";
      };

      nix = {
        optimise.automatic = lib.mkDefault true;
        settings = {
          warn-dirty = true;
          auto-optimise-store = false;
          experimental-features = [
            "nix-command"
            "flakes"
            "pipe-operators"
          ];
          download-buffer-size = lib.mkDefault (1024 * 1024 * 1024);
          extra-substituters = [
            "https://nix-community.cachix.org"
          ];
          extra-trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          ];
        };
      };

      programs.nh = {
        enable = true;
        flake = lib.mkDefault "/home/${config.systemConstants.mainUser}/.nixos";
        clean = {
          enable = lib.mkDefault true;
          dates = lib.mkDefault "weekly";
          extraArgs = lib.mkDefault "--keep-since 7d --keep 3";
        };
      };
    };

  flake.modules.homeManager.system-minimal =
    { config, lib, ... }:
    {
      home.homeDirectory = lib.mkDefault "/home/${config.home.username}";
      home.stateVersion = "25.05";
    };
}
