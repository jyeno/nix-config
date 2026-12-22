{ inputs, ... }:
{
  flake-file.inputs.low-latency-layer = {
    url = "github:nmetschke/nixos-low-latency-layer";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.lowlatency =
    { pkgs, ... }:
    {
      hardware.graphics.extraPackages = [
        inputs.low-latency-layer.packages.${pkgs.stdenv.hostPlatform.system}.low-latency-layer
      ];
    };
}
