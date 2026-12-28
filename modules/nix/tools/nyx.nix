{ inputs, ... }:
{
  # Nix flake for bleeding-edge and unreleased packages (e.g., mesa_git, linux_cachyos)
  # https://github.com/chaotic-cx/nyx
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  flake.modules.nixos.nyx = {
    nix.settings = {
      extra-substituters = [ "https://nyx-cache.chaotic.cx" ];
      extra-trusted-public-keys = [
        "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
      ];
    };

    imports = [ inputs.chaotic.nixosModules.default ];
  };
}
