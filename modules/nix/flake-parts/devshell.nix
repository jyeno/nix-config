{
  perSystem =
    { config, pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        inherit (config.pre-commit) shellHook;
        packages =
          with pkgs;
          [
            nixfmt
            statix
            deadnix
            pre-commit
          ]
          ++ [
            config.packages.nix-preview
            config.packages.update-pkgs
          ]
          ++ config.pre-commit.settings.enabledPackages;
      };
    };
}
