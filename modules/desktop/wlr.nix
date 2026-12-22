{ self, ... }:
{
  flake.modules.nixos.desktop-wlr = {
    home-manager.sharedModules = [
      self.modules.homeManager.desktop-wlr
      self.modules.homeManager.desktop-ashell
      self.modules.homeManager.desktop-idlelock
    ];

    services.seatd.enable = true;
  };

  flake.modules.homeManager.desktop-wlr =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      wlTarget = config.wayland.systemd.target;
      mkWlServiceUnit = {
        Unit = {
          Requisite = [ wlTarget ];
          ConditionEnvironment = "WAYLAND_DISPLAY";
        };
      };
    in
    {
      home.packages = with pkgs; [
        wl-clipboard
        wayland-utils
      ];

      wayland.systemd.target = "wl-session.target";

      systemd.user.targets.wl-session = {
        Unit = {
          Description = "Standalone Wayland compositor session";
          Documentation = [ "man:systemd.special(7)" ];
          BindsTo = [ "graphical-session.target" ];
          Wants = [
            "graphical-session-pre.target"
          ];
          After = [
            "graphical-session-pre.target"
            "graphical-session.target"
          ];
          Conflicts = [
            "plasma-workspace.target"
            "plasma-workspace-wayland.target"
            "niri-shutdown.target"
            "wayland-session-shutdown.target"
          ];
        };
      };

      systemd.user.services = {
        cliphist = lib.recursiveUpdate mkWlServiceUnit {
          Service.RestartSec = 2;
        };
        cliphist-images = lib.recursiveUpdate mkWlServiceUnit {
          Service.RestartSec = 2;
        };
        wlsunset = lib.recursiveUpdate mkWlServiceUnit {
          Service = {
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
        swaync = mkWlServiceUnit;
        wpaperd = mkWlServiceUnit;
      };

      home.sessionVariables = lib.mkDefault {
        NIXOS_OZONE_WL = "1";
        __GL_GSYNC_ALLOWED = "1";
        __GL_VRR_ALLOWED = "1";
        _JAVA_AWT_WM_NONEREPARENTING = "1";
        DISABLE_QT5_COMPAT = "0";
        ANKI_WAYLAND = "1";
        DIRENV_LOG_FORMAT = "";
        QT_AUTO_SCREEN_SCALE_FACTOR = "1";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        MOZ_ENABLE_WAYLAND = "1";
        MOZ_DBUS_REMOTE = "1";
        BEMENU_BACKEND = "wayland";
        ECORE_EVAS_ENGINE = "wayland_egl";
        ELM_ENGINE = "wayland_egl";
        XDG_SESSION_TYPE = "wayland";
        CLUTTER_BACKEND = "wayland";
        WAYLAND = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        GDK_BACKEND = "wayland";
      };
      services = {
        cliphist.enable = lib.mkDefault true;
        wlsunset = {
          enable = true;
          systemdTarget = wlTarget;
          sunrise = "7:30";
          sunset = "19:30";
          gamma = 0.8;
        };
        swaync = {
          enable = true;
          settings = {
            positionX = "left";
            positionY = "top";
            cssPriority = "user";

            layer = "overlay";
            control-center-layer = "top";
            layer-shell = true;

            notification-window-width = 400;
            notification-icon-size = 64;
            notification-body-image-height = 200;
            notification-body-image-width = 200;
            notification-2fa-action = false;
            notification-inline-replies = false;

            timeout = 5;
            timeout-critical = 0;

            keyboard-shortcuts = true;
            image-visibility = "when-available";
            hide-on-clear = true;
            hide-on-action = true;
            text-empty = "No Notifications";
            script-fail-notify = true;
            widgets = [
              "dnd"
              "title"
              "notifications"
            ];
            widget-config = {
              notifications = {
                vexpand = false;
              };
              dnd = {
                text = "Do Not Disturb";
              };
              title = {
                text = "Notifications";
                clear-all-button = true;
                button-text = " 󰆴 ";
              };
            };
          };
        };
        wpaperd.enable = true;
        hyprpaper.enable = lib.mkForce false;
      };

      programs = {
        imv.enable = lib.mkDefault true;
        fuzzel.enable = lib.mkDefault true;
      };
    };
}
