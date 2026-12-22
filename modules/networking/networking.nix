{
  flake.modules.nixos.networking =
    {
      lib,
      ...
    }:
    {
      networking = {
        domain = lib.mkDefault "nirvana.jyeno.cc";
        firewall = {
          enable = lib.mkDefault true;
          allowedTCPPorts = lib.mkDefault [ 22 ];
        };
        nftables.enable = lib.mkDefault true;
        nameservers = lib.mkDefault [
          "127.0.0.1"
          "1.1.1.1"
        ];
      };
    };
}
