{
  flake.modules.nixos.systemd-boot =
    { lib, pkgs, ... }:
    {
      boot.loader = {
        systemd-boot = {
          enable = lib.mkDefault true;
          configurationLimit = 10;
          netbootxyz.enable = true;
          extraEntries = lib.mkIf pkgs.stdenv.hostPlatform.isAarch64 {
            "netboot_arm64.conf" = ''
              title netboot_arm64
              efi /efi/netboot_arm64.efi
            '';
          };
          extraFiles = lib.mkIf pkgs.stdenv.hostPlatform.isAarch64 {
            "efi/netboot_arm64.efi" = ../../../extras/netboot_arm64.efi;
          };
        };
        efi.canTouchEfiVariables = lib.mkDefault true;
      };
    };
}
