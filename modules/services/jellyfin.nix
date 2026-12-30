{
  flake.modules.nixos.services-jellyfin =
    { config, ... }:
    {
      services.jellyfin = {
        enable = true;
        openFirewall = true;
        user = config.systemConstants.mainUser;
      };
    };
}
