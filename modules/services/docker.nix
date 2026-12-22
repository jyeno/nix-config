{ self, ... }:
{
  flake.modules.nixos.services-docker =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [ (self.lib.privateDir ".local/share/docker") ];
        })
      ];

      virtualisation.docker = {
        enable = true;
        autoPrune.enable = true;
        rootless = {
          enable = true;
          setSocketVariable = true;
        };
        extraPackages = [ pkgs.docker-compose ];
      };
    };
}
