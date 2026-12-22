{ inputs, ... }:
{
  imports = [
    inputs.flake-file.flakeModules.dendritic
  ];

  flake-file.inputs.flake-file.url = "github:vic/flake-file";

  systems = [
    "aarch64-linux"
    "x86_64-linux"
  ];
}
