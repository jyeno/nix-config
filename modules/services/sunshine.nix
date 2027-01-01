{ self, ... }:
{
  flake.modules.nixos.services-sunshine =
    { lib, ... }:
    {
      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [ ".config/sunshine" ];
        })
      ];

      services.sunshine = {
        enable = true;
        autoStart = lib.mkDefault true;
        openFirewall = true;
        capSysAdmin = true;
        settings = {
          capture = lib.mkDefault "portal";
          encoder = lib.mkDefault "vaapi";
        };
      };
    };
}
