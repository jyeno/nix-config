{
  flake.modules.nixos.gaming-lact =
    { lib, ... }:
    {
      hardware.amdgpu.overdrive.enable = true;
      services.lact = {
        enable = true;
        settings = {
          version = lib.mkDefault 7;
          daemon = {
            log_level = lib.mkDefault "info";
            admin_groups = lib.mkDefault [ "wheel" ];
            disable_clocks_cleanup = lib.mkDefault false;
          };
          current_profile = lib.mkDefault null;
          auto_switch_profiles = lib.mkDefault false;
          apply_settings_timer = lib.mkDefault 5;
        };
      };
    };
}
