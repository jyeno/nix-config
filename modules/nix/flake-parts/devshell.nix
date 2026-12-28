{
  perSystem =
    { pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        packages = with pkgs; [
          nixfmt
          statix
          deadnix
          pre-commit
        ];
      };
    };
}
