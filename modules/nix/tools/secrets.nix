{ inputs, ... }:
{
  # age-encrypted secrets for NixOS / Darwin and Home Manager
  # https://github.com/ryantm/agenix
  flake-file.inputs.agenix = {
    url = "github:ryantm/agenix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules = {
    nixos.secrets =
      { pkgs, ... }:
      {
        imports = [
          inputs.agenix.nixosModules.default
        ];
        environment.systemPackages = [ inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default ];
      };

    homeManager.secrets = {
      imports = [
        inputs.agenix.homeManagerModules.default
      ];
    };
  };
}
