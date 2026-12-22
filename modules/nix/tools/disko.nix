{ inputs, ... }:
{
  # Declarative disk partitioning and formatting using nix
  # https://github.com/nix-community/disko
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.disko = {
    imports = [
      inputs.disko.nixosModules.default
    ];
  };
}
