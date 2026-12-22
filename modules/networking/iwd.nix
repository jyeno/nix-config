{
  flake.modules.nixos.iwd = {
    networking.wireless.iwd = {
      enable = true;
      settings = {
        General.EnableNetworkConfiguration = true;
        IPv6.Enabled = true;
        Settings.AutoConnect = true;
      };
    };
  };
}
