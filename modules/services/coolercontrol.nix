{ self, ... }:
{
  flake.modules.nixos.services-coolercontrol =
    { config, ... }:
    {
      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [ ".config/org.coolercontrol.CoolerControl" ];
        })
      ];

      programs.coolercontrol.enable = true;

      environment = self.lib.mkIfPersistence config {
        persistence."${config.systemConstants.persistDir}".directories = [
          "/etc/coolercontrol"
          "/var/lib/coolercontrol"
        ];
      };
    };
}
