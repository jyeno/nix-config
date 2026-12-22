{
  flake.modules.nixos.desktop-amd =
    { pkgs, ... }:
    {
      hardware = {
        graphics = {
          enable = true;
          enable32Bit = pkgs.stdenv.hostPlatform.isx86_64;
          extraPackages = with pkgs; [
            vulkan-loader
            vulkan-validation-layers
          ];
        };
        amdgpu.initrd.enable = true;
      };
    };
}
