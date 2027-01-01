{ self, ... }:
{
  flake.modules.homeManager.emu-switch =
    {
      pkgs,
      config,
      ...
    }:
    let
      mkSandboxedEmu =
        {
          package,
          appId,
          extraRw,
        }:
        self.lib.mkSandboxedGui pkgs (
          { sloth, ... }:
          {
            app.package = package;
            flatpak.appId = appId;
            bubblewrap.bind = {
              rw = (extraRw sloth) ++ [
                (sloth.mkdir (sloth.concat' sloth.homeDir "/games"))
              ];
              ro = [
                "/run/udev"
                "/sys/class/input"
                "/sys/class/hidraw"
              ];
              dev = [
                "/dev/input"
                "/dev/bus/usb"
              ];
            };
          }
        );
    in
    {
      imports = [
        self.modules.homeManager.mutableFiles
        (self.lib.mkHomePersistence {
          # .local/share/eden and .local/share/azahar-emu are persisted & synced by services-syncthing
          directories = [
            ".config/Ryujinx"
            ".config/eden"
            ".config/azahar-emu"
          ];
        })
      ];
      home.packages = [
        (mkSandboxedEmu {
          package = pkgs.ryubing;
          appId = "app.ryujinx.Ryujinx";
          extraRw = sloth: [
            (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/Ryujinx"))
          ];
        })
        (mkSandboxedEmu {
          package = pkgs.eden;
          appId = "dev.eden_emu.eden";
          extraRw = sloth: [
            (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/eden"))
            (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/eden"))
          ];
        })
        # (mkSandboxedEmu {
        #   package = pkgs.azahar;
        #   appId = "org.azahar_emu.Azahar";
        #   extraRw = sloth: [
        #     (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/azahar-emu"))
        #     (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/azahar-emu"))
        #   ];
        # })
      ];

      xdg.configFile."Ryujinx/system/Profiles.json" = {
        force = true;
        mutable = true;
        text = builtins.toJSON {
          profiles = [
            {
              user_id = "00000000000000010000000000000000";
              name = config.home.username;
              account_state = "Open";
              online_play_state = "Closed";
              last_modified_timestamp = 1767045505;
            }
          ];
          last_opened = "00000000000000010000000000000000";
        };
      };
    };
}
