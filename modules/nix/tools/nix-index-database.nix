{ inputs, ... }:
{
  # Pre-built weekly nix-index databases
  # https://github.com/nix-community/nix-index-database
  flake-file.inputs.nix-index-database = {
    url = "github:nix-community/nix-index-database";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules = {
    nixos.nix-index-database.imports = [
      inputs.nix-index-database.nixosModules.nix-index
    ];
    homeManager.nix-index-database.imports = [
      inputs.nix-index-database.homeModules.nix-index
    ];
  };
}
