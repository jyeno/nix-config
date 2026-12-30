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
        pkgs.deadlock-mod-manager
      ];
    };
}
