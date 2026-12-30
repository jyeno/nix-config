{
  flake.modules.nixos.desktop-nvidia =
    {
      pkgs,
      config,
      ...
    }:
    {
      boot.kernelParams = [ "nvidia-drm.fbdev=1" ];
      hardware = {
        graphics = {
          enable = true;
          enable32Bit = pkgs.stdenv.hostPlatform.isx86_64;
        };
        nvidia = {
          modesetting.enable = true;
          powerManagement.enable = false;
          powerManagement.finegrained = false;
          open = false;
          nvidiaSettings = true;
          package = config.boot.kernelPackages.nvidiaPackages.latest;

          prime.offload = {
            enable = true;
            enableOffloadCmd = true;
          };
        };
      };
      services.xserver.videoDrivers = [ "nvidia" ];

      environment.systemPackages = with pkgs; [
        nvtop
      ];
    };
}
