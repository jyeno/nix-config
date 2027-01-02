{
  inputs,
  self,
  ...
}:
{
  flake-file.inputs = {
    niri-spicy = {
      url = "github:losnoco/niri?ref=spicy-main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    smithay-spicy = {
      url = "github:losnoco/smithay?ref=spicy-master";
      flake = false;
    };
  };

  flake.modules.nixos.desktop-niri =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [
        self.modules.homeManager.desktop-niri
      ];

      environment.systemPackages = [ pkgs.shaderc ];
      programs.niri = {
        package = inputs.niri-spicy.packages.${pkgs.stdenv.hostPlatform.system}.niri.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
            pkgs.cmake
            pkgs.git
            pkgs.python3
          ];
          env = (old.env or { }) // {
            CMAKE_POLICY_VERSION_MINIMUM = "3.5";
          };
          postUnpack = (old.postUnpack or "") + ''
            cp -r --no-preserve=mode,ownership ${inputs.smithay-spicy} $sourceRoot/../smithay
            chmod -R u+w $sourceRoot/../smithay
          '';
        });
        enable = true;
      };

      # Start wl-session.target once niri --session signals readiness (WAYLAND_DISPLAY/NIRI_SOCKET exported)
      systemd.user.services.niri = {
        wants = [ "wl-session.target" ];
        before = [ "wl-session.target" ];
      };
    };

  flake.modules.homeManager.desktop-niri =
    {
      config,
      lib,
      ...
    }:
    let
      inherit (config.desktopConstants.keyboard) xkb repeatDelay repeatRate;

      mkActions = lib.mapAttrs (_: action: { "${action}" = { }; });
      mkActionProps = bind: action: props: {
        "${bind}" = {
          _props = props;
          "${action}" = { };
        };
      };

      userBinds = builtins.listToAttrs (
        map (
          bind:
          let
            prefix = if bind.mod == "" then "" else "${bind.mod}+";
          in
          {
            name = "${prefix}${builtins.concatStringsSep "+" bind.keys}";
            value = {
              spawn = lib.splitString " " bind.cmd;
            }
            // lib.optionalAttrs (bind.extras ? locked) {
              _props.allow-when-locked = bind.extras.locked;
            };
          }
        ) config.desktopConstants.keyboard.binds
      );

      workspaceBinds = builtins.listToAttrs (
        lib.concatMap (n: [
          {
            name = "Mod+${toString n}";
            value.focus-workspace = n;
          }
          {
            name = "Mod+Ctrl+${toString n}";
            value.move-column-to-workspace = n;
          }
        ]) (lib.range 1 9)
      );

      simpleBinds = mkActions {
        "Mod+Shift+Slash" = "show-hotkey-overlay";

        "Mod+Left" = "focus-column-left";
        "Mod+Down" = "focus-window-down";
        "Mod+Up" = "focus-window-up";
        "Mod+Right" = "focus-column-right";
        "Mod+H" = "focus-column-left";
        "Mod+J" = "focus-window-down";
        "Mod+K" = "focus-window-up";
        "Mod+L" = "focus-column-right";

        "Mod+Ctrl+Left" = "move-column-left";
        "Mod+Ctrl+Down" = "move-window-down";
        "Mod+Ctrl+Up" = "move-window-up";
        "Mod+Ctrl+Right" = "move-column-right";
        "Mod+Ctrl+H" = "move-column-left";
        "Mod+Ctrl+J" = "move-window-down";
        "Mod+Ctrl+K" = "move-window-up";
        "Mod+Ctrl+L" = "move-column-right";

        "Mod+Home" = "focus-column-first";
        "Mod+End" = "focus-column-last";
        "Mod+Ctrl+Home" = "move-column-to-first";
        "Mod+Ctrl+End" = "move-column-to-last";

        "Mod+Shift+Left" = "focus-monitor-left";
        "Mod+Shift+Down" = "focus-monitor-down";
        "Mod+Shift+Up" = "focus-monitor-up";
        "Mod+Shift+Right" = "focus-monitor-right";
        "Mod+Shift+H" = "focus-monitor-left";
        "Mod+Shift+J" = "focus-monitor-down";
        "Mod+Shift+K" = "focus-monitor-up";
        "Mod+Shift+L" = "focus-monitor-right";

        "Mod+Shift+Ctrl+Left" = "move-column-to-monitor-left";
        "Mod+Shift+Ctrl+Down" = "move-column-to-monitor-down";
        "Mod+Shift+Ctrl+Up" = "move-column-to-monitor-up";
        "Mod+Shift+Ctrl+Right" = "move-column-to-monitor-right";
        "Mod+Shift+Ctrl+H" = "move-column-to-monitor-left";
        "Mod+Shift+Ctrl+J" = "move-column-to-monitor-down";
        "Mod+Shift+Ctrl+K" = "move-column-to-monitor-up";
        "Mod+Shift+Ctrl+L" = "move-column-to-monitor-right";

        "Mod+Page_Down" = "focus-workspace-down";
        "Mod+Page_Up" = "focus-workspace-up";
        "Mod+U" = "focus-workspace-down";
        "Mod+I" = "focus-workspace-up";
        "Mod+Ctrl+Page_Down" = "move-column-to-workspace-down";
        "Mod+Ctrl+Page_Up" = "move-column-to-workspace-up";
        "Mod+Ctrl+U" = "move-column-to-workspace-down";
        "Mod+Ctrl+I" = "move-column-to-workspace-up";

        "Mod+Shift+Page_Down" = "move-workspace-down";
        "Mod+Shift+Page_Up" = "move-workspace-up";
        "Mod+Shift+U" = "move-workspace-down";
        "Mod+Shift+I" = "move-workspace-up";

        "Mod+WheelScrollRight" = "focus-column-right";
        "Mod+WheelScrollLeft" = "focus-column-left";
        "Mod+Ctrl+WheelScrollRight" = "move-column-right";
        "Mod+Ctrl+WheelScrollLeft" = "move-column-left";

        "Mod+Shift+WheelScrollDown" = "focus-workspace-down";
        "Mod+Shift+WheelScrollUp" = "focus-workspace-up";
        "Mod+Ctrl+Shift+WheelScrollDown" = "move-column-right";
        "Mod+Ctrl+Shift+WheelScrollUp" = "move-column-left";

        "Mod+Tab" = "focus-workspace-previous";
        "Mod+BracketLeft" = "consume-or-expel-window-left";
        "Mod+BracketRight" = "consume-or-expel-window-right";
        "Mod+Comma" = "consume-window-into-column";
        "Mod+Period" = "expel-window-from-column";

        "Mod+R" = "switch-preset-column-width";
        "Mod+Shift+R" = "switch-preset-window-height";
        "Mod+Ctrl+R" = "reset-window-height";
        "Mod+F" = "maximize-column";
        "Mod+Shift+F" = "fullscreen-window";
        "Mod+Ctrl+F" = "expand-column-to-available-width";
        "Mod+C" = "center-column";
        "Mod+Ctrl+C" = "center-visible-columns";

        "Mod+V" = "toggle-window-floating";
        "Mod+Shift+V" = "switch-focus-between-floating-and-tiling";
        "Mod+W" = "toggle-column-tabbed-display";

        "Print" = "screenshot";
        "Ctrl+Print" = "screenshot-screen";
        "Alt+Print" = "screenshot-window";

        "Mod+Shift+E" = "quit";
        "Ctrl+Alt+Delete" = "quit";
        "Mod+Shift+P" = "power-off-monitors";
      };

      propBinds =
        (mkActionProps "Mod+O" "toggle-overview" { repeat = false; })
        // (mkActionProps "Mod+Q" "close-window" { repeat = false; })
        // (mkActionProps "Mod+WheelScrollDown" "focus-column-right" { cooldown-ms = 150; })
        // (mkActionProps "Mod+WheelScrollUp" "focus-column-left" { cooldown-ms = 150; })
        // (mkActionProps "Mod+Ctrl+WheelScrollDown" "move-column-to-workspace-down" { cooldown-ms = 150; })
        // (mkActionProps "Mod+Ctrl+WheelScrollUp" "move-column-to-workspace-up" { cooldown-ms = 150; })
        // (mkActionProps "Mod+Escape" "toggle-keyboard-shortcuts-inhibit" { allow-inhibiting = false; })
        // {
          "Mod+Minus".set-column-width = "-10%";
          "Mod+Equal".set-column-width = "+10%";
          "Mod+Shift+Minus".set-window-height = "-10%";
          "Mod+Shift+Equal".set-window-height = "+10%";
        };
    in
    {
      imports = [
        self.modules.homeManager.desktop-constants
      ];

      wayland.windowManager.niri = {
        enable = true;
        # NixOS programs.niri already provides niri-spicy, its systemd units, and xdg.portal
        package = null;
        portalPackage = null;
        systemd.enable = false;
        checkConfig = false;
        settings = {
          screenshot-path = "~/Pictures/screenshot_%Y-%m-%d %H-%M-%S.png";
          prefer-no-csd = { };

          environment = {
            QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
            QT_QPA_PLATFORM = "wayland;xcb";
            GDK_BACKEND = "wayland";
            CLUTTER_BACKEND = "wayland";
            ECORE_EVAS_ENGINE = "wayland_egl";
            ELM_ENGINE = "wayland_egl";
            BEMENU_BACKEND = "wayland";
          };

          cursor = {
            hide-when-typing = true;
            hide-after-inactive-ms = 1000;
          };

          input = {
            focus-follows-mouse = { };

            keyboard = {
              xkb = {
                inherit (xkb) layout variant options;
              };
              repeat-delay = repeatDelay;
              repeat-rate = repeatRate;
              track-layout = "global";
            };
            touchpad = {
              tap = { };
              dwt = { };
              accel-speed = 0.2;
              accel-profile = "flat";
              scroll-method = "two-finger";
            };
            mouse = {
              accel-speed = 1.0;
              accel-profile = "flat";
              scroll-method = "no-scroll";
            };
          };

          layout = {
            center-focused-column = "never";
            default-column-width.proportion = 0.43;
            focus-ring = {
              width = 4;
              active-color = config.lib.stylix.colors.withHashtag.base0D or "#7fc8ff";
              inactive-color = config.lib.stylix.colors.withHashtag.base03 or "#505050";
            };
          };

          hotkey-overlay.skip-at-startup = { };

          debug = {
            vulkan-renderer = { };
            enable-overlay-planes = { };
          };

          _children = [
            {
              window-rule._children = [
                {
                  match._props = {
                    app-id = ''^org\.keepassxc\.KeePassXC$'';
                  };
                }
                { open-floating = true; }
                { block-out-from = "screen-capture"; }
              ];
            }
            {
              window-rule._children = [
                {
                  match._props = {
                    app-id = "firefox$";
                    title = "^Picture-in-Picture$";
                  };
                }
                { open-floating = true; }
              ];
            }
          ];

          binds = userBinds // simpleBinds // workspaceBinds // propBinds;
        };
      };
    };
}
