{ inputs, ... }:
{
  # age-encrypted secrets for NixOS / Darwin and Home Manager
  # https://github.com/ryantm/agenix
  flake-file.inputs = {
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    secrets = {
      url = "git+ssh://git@github.com/jyeno/secrets-me?shallow=1";
      flake = false;
    };
  };

  flake.modules.nixos.secrets =
    { pkgs, ... }:
    {
      imports = [
        inputs.agenix.nixosModules.default
      ];
      environment.systemPackages = [ inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default ];
    };

  flake.modules.homeManager.secrets = {
    imports = [
      inputs.agenix.homeManagerModules.default
    ];
  };
}
