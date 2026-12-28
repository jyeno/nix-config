{ self, ... }:
{
  flake.modules.nixos.gaming-dlmod-manager =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [
            ".config/dev.stormix.deadlock-mod-manager"
            ".local/share/dev.stormix.deadlock-mod-manager"
          ];
        })
      ];

      environment.systemPackages = [
        # Workaround: nixpkgs pins pnpm-11.27.0 (marked insecure: CVE-2026-151531/151532);
        # pnpm_11 (11.29.1) is patched and matches the cached pnpmDeps hash.
        (pkgs.deadlock-mod-manager.override {
          pnpm_11_27_0 = pkgs.pnpm_11;
        })
      ];
    };
}
