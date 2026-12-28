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

      services.earlyoom.enable = lib.mkDefault true;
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
