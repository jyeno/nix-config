{
  inputs,
  self,
  lib,
  ...
}:
{
  # Helper functions for creating system / home-manager configurations

  options.flake.lib = lib.mkOption {
    type = lib.types.attrsOf lib.types.unspecified;
    default = { };
  };

  config.flake.lib = {
    mkNixos = system: name: {
      ${name} = inputs.nixpkgs.lib.nixosSystem {
        modules = [
          self.modules.nixos.${name}
          { nixpkgs.hostPlatform = lib.mkDefault system; }
        ];
      };
    };

    mkHomeManager = system: name: {
      ${name} = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          self.modules.homeManager.${name}
        ];
      };
    };

    mkNixOnDroid = name: {
      ${name} = inputs.nix-on-droid.lib.nixOnDroidConfiguration {
        pkgs = import inputs.nix-on-droid.inputs.nixpkgs {
          system = "aarch64-linux";
          config.allowUnfree = true;
          overlays = [ inputs.nix-on-droid.overlays.default ];
        };
        modules = [
          self.modules.nixOnDroid.${name}
        ];
      };
    };
  };
}
