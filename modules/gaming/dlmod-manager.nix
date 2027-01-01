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
        (self.lib.mkSandboxedGui pkgs (
          { sloth, ... }:
          {
            app.package = pkgs.deadlock-mod-manager;
            flatpak.appId = "dev.stormix.deadlock-mod-manager";
            bubblewrap.bind.rw = [
              (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/dev.stormix.deadlock-mod-manager"))
              (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/dev.stormix.deadlock-mod-manager"))
              (sloth.concat' sloth.xdgDataHome "/Steam")
              (sloth.concat' sloth.homeDir "/.steam")
              (sloth.concat' sloth.homeDir "/games")
            ];
          }
        ))
      ];
    };
}
