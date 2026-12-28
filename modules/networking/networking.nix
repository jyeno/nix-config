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
        };
        nftables.enable = lib.mkDefault true;
        nameservers = lib.mkDefault [
          "127.0.0.1"
          "1.1.1.1"
        ];
      };
    };
}
