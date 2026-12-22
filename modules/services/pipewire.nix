{ self, ... }:
{
  flake.modules.nixos.services-pipewire = {
    home-manager.sharedModules = [
      (self.lib.mkHomePersistence {
        directories = [ ".local/state/wireplumber" ]; # dont lose state of audio devices
      })
    ];

    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
  };
}
