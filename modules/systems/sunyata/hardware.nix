{ self, ... }:
{
  flake.modules.nixos.sunyata = {
    services.lact.settings.gpus."1002:73DF-1458:2331-0000:03:00.0" = {
      fan_control_enabled = false;
      power_cap = 186.0;
      performance_level = "auto";
      min_core_clock = 2400;
      max_core_clock = 2600;
      voltage_offset = -30;
    };

    # Pin Sunshine to the dGPU PCI path so boot order cannot swap renderD128/129 with the iGPU
    services.sunshine.settings.adapter_name = "/dev/dri/by-path/pci-0000:03:00.0-render";

    home-manager.sharedModules = [
      (
        {
          config,
          lib,
          options,
          ...
        }:
        {
          imports = [ self.modules.homeManager.mutableFiles ];

          config = lib.mkMerge [
            (lib.optionalAttrs (options.wayland.windowManager ? niri) {
              wayland.windowManager.niri.settings._children = lib.mkIf config.wayland.windowManager.niri.enable [
                {
                  output = {
                    _args = [ "DP-1" ];
                    hdr = {
                      _props.mode = "on";
                      reference-luminance = 250;
                    };
                    variable-refresh-rate = { };
                  };
                }
              ];
            })
            (lib.optionalAttrs (options.wayland.windowManager ? hyprland) {
              wayland.windowManager.hyprland.settings.monitor =
                lib.mkIf config.wayland.windowManager.hyprland.enable
                  [
                    "DP-1, 3440x1440@165, 0x0, 1, bitdepth, 10, cm, hdr, sdrbrightness, 1.2, sdrsaturation, 0.98, vrr, 1"
                  ];
            })
            (lib.optionalAttrs (options.programs ? plasma) {
              programs.plasma.input.mice = lib.mkIf config.programs.plasma.enable [
                {
                  acceleration = 0.5;
                  vendorId = "1d57";
                  productId = "fa65";
                  name = "LXDDZ 2.4G 8K HS Receiver ";
                  accelerationProfile = "none";
                  scrollSpeed = 1;
                  naturalScroll = false;
                  enable = true;
                }
              ];

              home.file.".config/kwinoutputconfig.json" = lib.mkIf config.programs.plasma.enable {
                force = true;
                mutable = true;
                text = builtins.toJSON [
                  {
                    data = [
                      {
                        allowSdrSoftwareBrightness = true;
                        autoRotation = "InTabletMode";
                        brightness = 1;
                        colorPowerTradeoff = "PreferEfficiency";
                        colorProfileSource = "sRGB";
                        connectorName = "DP-1";
                        edidHash = "b3e79804fc4869bddefc8ec3849f2628";
                        edidIdentifier = "ICB 13312 0 22 2022 0";
                        highDynamicRange = true;
                        iccProfilePath = "";
                        mode = {
                          height = 1440;
                          refreshRate = 165001;
                          width = 3440;
                        };
                        overscan = 0;
                        rgbRange = "Automatic";
                        scale = 1;
                        sdrBrightness = 250;
                        sdrGamutWideness = 0;
                        transform = "Instant";
                        vrrPolicy = "Automatic";
                        wideColorGamut = true;
                      }
                    ];
                    name = "outputs";
                  }
                  {
                    data = [
                      {
                        lidClosed = false;
                        outputs = [
                          {
                            enabled = true;
                            outputIndex = 0;
                            position = {
                              x = 0;
                              y = 0;
                            };
                            priority = 0;
                          }
                        ];
                      }
                    ];
                    name = "setups";
                  }
                ];
              };
            })
          ];
        }
      )
    ];
  };
}
