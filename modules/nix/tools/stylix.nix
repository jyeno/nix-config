{ inputs, ... }:
{
  # Theming framework for NixOS, Home Manager, nix-darwin, and Nix-on-Droid
  # https://github.com/nix-community/stylix
  flake-file.inputs.stylix = {
    url = "github:nix-community/stylix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules = {
    nixos.stylix.imports = [ inputs.stylix.nixosModules.stylix ];
    homeManager.stylix.imports = [ inputs.stylix.homeModules.stylix ];
    nixOnDroid.stylix.imports = [ inputs.stylix.nixOnDroidModules.stylix ];
  };
}
