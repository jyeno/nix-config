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
          ++ config.pre-commit.settings.enabledPackages;
      };
    };
}
