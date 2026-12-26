{ lib, ... }:
{
  # Nix environment on Android (proot-based)
  # https://github.com/nix-community/nix-on-droid
  # Intentionally does NOT follow nixos-unstable nixpkgs so the Android runtime
  # stays stable; user packages come from standalone homeConfigurations on unstable.
  options.flake.nixOnDroidConfigurations = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = { };
  };

  config.flake-file.inputs.nix-on-droid = {
    url = "github:nix-community/nix-on-droid/release-24.05";
  };
}
