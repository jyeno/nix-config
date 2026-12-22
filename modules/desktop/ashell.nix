{
  flake.modules.homeManager.desktop-ashell =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      wlTarget = config.wayland.systemd.target;
    in
    {
      systemd.user.services.ashell = {
        Unit = {
          Requisite = [ wlTarget ];
          PartOf = [ wlTarget ];
          ConditionEnvironment = "WAYLAND_DISPLAY";
        };
        Service.RestartSec = 2;
      };

      programs.ashell = {
        enable = true;
        systemd = {
          enable = true;
          target = wlTarget;
        };
        settings =
          let
            ghostty = lib.getExe pkgs.ghostty;
            pavucontrol = lib.getExe pkgs.pavucontrol;
            lockCmd = "${lib.getExe pkgs.hyprlock} &";
            clockFormat = "%d/%m/%Y %I:%M %p";
            fuzzel = lib.getExe pkgs.fuzzel;
            cliphist = lib.getExe pkgs.cliphist;
            clipboard = "selected=$(${cliphist} list | ${fuzzel} -d) && echo \"$selected\" | ${cliphist} decode | wl-copy";
            textCap = 150;
          in
          {
            logging.level = "error";
            outputs = "All";
            position = "Bottom";
            window_title.truncate_title_after_length = textCap;
            modules = {
              left = [
                "AppLauncher"
                "Workspaces"
                "WindowTitle"
              ];
              center = [ "MediaPlayer" ];
              right = [
                "Tray"
                "SystemInfo"
                [
                  "Clipboard"
                  "Privacy"
                  "Settings"
                ]
                "Tempo"
              ];
            };
            CustomModule = [
              {
                name = "AppLauncher";
                icon = "";
                command = fuzzel;
              }
              {
                name = "Clipboard";
                icon = "󰅍";
                command = clipboard;
              }
            ];
            workspaces = {
              visibility_mode = "All";
              enable_workspace_filling = false;
            };
            system_info = {
              cpu = {
                warn_threshold = 60;
                alert_threshold = 80;
              };
              memory = {
                warn_threshold = 70;
                alert_threshold = 85;
              };
              temperature = {
                warn_threshold = 60;
                alert_threshold = 80;
              };
            };

            tempo.clock_format = clockFormat;
            notifications = {
              format = "%H:%M";
              show_timestamps = true;
              show_bodies = true;
            };

            media_player.max_text_length = textCap;

            settings = {
              lock_cmd = lockCmd;
              audio_sinks_more_cmd = "${pavucontrol} -t 3";
              audio_sources_more_cmd = "${pavucontrol} -t 4";
              wifi_more_cmd = "${ghostty} -e iwctl";
              vpn_more_cmd = "${ghostty} -e iwctl";
              bluetooth_more_cmd = "${ghostty} --command=bluetoothctl";
              battery_format = "IconAndPercentage";
              peripheral_battery_format = "Icon";
              microphone_indicator_format = "IconAndPercentage";
              network_indicator_format = "IconAndPercentage";
              bluetooth_indicator_format = "Icon";
            };

            appearance = {
              bar.surface = "transparent";
              opacity = 1.0;
            };
          };
      };
    };
}
