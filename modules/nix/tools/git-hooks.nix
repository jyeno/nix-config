{ inputs, ... }:
{
  # Declarative Git pre-commit hooks via flake-parts
  # https://github.com/cachix/git-hooks.nix
  flake-file.inputs.git-hooks = {
    url = "github:cachix/git-hooks.nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  imports = [
    inputs.git-hooks.flakeModule
  ];

  perSystem = {
    pre-commit = {
      check.enable = true;
      settings.hooks = {
        # Nix style & linters
        nixfmt.enable = true;
        statix = {
          enable = true;
          excludes = [ "^flake\\.nix$" ];
          settings.ignore = [ "flake.nix" ];
        };
        deadnix = {
          enable = true;
          excludes = [ "^flake\\.nix$" ];
        };

        # General file hygiene & safety
        trim-trailing-whitespace.enable = true;
        end-of-file-fixer.enable = true;
        check-json.enable = true;
        check-yaml.enable = true;
        check-toml.enable = true;
        check-merge-conflicts.enable = true;
        check-symlinks.enable = true;
        check-added-large-files = {
          enable = true;
          excludes = [ "^extras/netboot_arm64\\.efi$" ];
        };
        detect-private-keys.enable = true;
      };
    };
  };
}
