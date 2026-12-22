{
  flake.modules.nixos.services-tailscale =
    { config, lib, ... }:
    {
      services.tailscale = {
        enable = true;
        useRoutingFeatures = lib.mkDefault "client";
        openFirewall = true;
      };

      networking.firewall.trustedInterfaces = [
        config.services.tailscale.interfaceName
      ];
    };
}
