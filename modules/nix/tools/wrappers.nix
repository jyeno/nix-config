{ inputs, ... }:
{
  # Library for using modules to wrap packages with configuration directly
  # https://github.com/BirdeeHub/nix-wrapper-modules
  flake-file.inputs.wrappers = {
    url = "github:BirdeeHub/nix-wrapper-modules";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Expose nix-wrapper-modules under flake.modules.flake so it can be imported when needed
  flake.modules.flake.wrappers = inputs.wrappers.flakeModules.wrappers;
}
