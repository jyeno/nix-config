{ self, ... }:
{
  # expansion of cli system for desktop use

  flake.modules.nixos.system-desktop =
    { lib, ... }:
    {
      imports = with self.modules.nixos; [
        system-cli
        zram

        services-home-dns
        services-pipewire
        services-bluetooth

        desktop-general
        desktop-pam
      ];

      programs.nix-ld.enable = lib.mkDefault true;

      # Keep runaway Nix builds inside the daemon's cgroup instead of thrashing the desktop
      systemd.services.nix-daemon.serviceConfig = {
        MemoryMax = lib.mkDefault "75%";
        MemorySwapMax = lib.mkDefault "2G";
      };

      services = {
        earlyoom.enable = lib.mkDefault true;
        fstrim.enable = lib.mkDefault true;
        bpftune.enable = lib.mkDefault true;
        fwupd.enable = lib.mkDefault true;
        smartd.enable = lib.mkDefault true;
      };
    };

  flake.modules.homeManager.system-desktop =
    { pkgs, ... }:
    {
      imports = with self.modules.homeManager; [
        system-cli

        cli-pass
        cli-players
        cli-mpd

        desktop-general
        desktop-easyeffects
      ];
      home.packages = with pkgs; [
        lm_sensors
        lsof
        usbutils
        pciutils
      ];
    };
}
