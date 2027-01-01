{
  flake.modules.homeManager.desktop-constants =
    { lib, pkgs, ... }:
    let
      bindType = lib.types.submodule {
        options = {
          mod = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "Primary modifier (e.g. SUPER, SHIFT, ALT, or empty).";
          };
          keys = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            description = "Key sequence after the primary modifier.";
          };
          cmd = lib.mkOption {
            type = lib.types.str;
            description = "Command executed when the binding is triggered.";
          };
          extras = lib.mkOption {
            type = lib.types.attrsOf lib.types.unspecified;
            default = { };
            description = "Optional WM-specific metadata (e.g. locked, description).";
          };
        };
      };

      steam = "/run/current-system/sw/bin/steam"; # configured on NixOS modules
      telegram = lib.getExe pkgs.materialgram;
      firefox = lib.getExe pkgs.firefox;
      wpctl = lib.getExe' pkgs.wireplumber "wpctl";
      defaultApp = type: "${lib.getExe pkgs.handlr-regex} launch ${type}";
      terminal = lib.getExe pkgs.ghostty;
      menu = lib.getExe pkgs.fuzzel;
      playerctl = lib.getExe pkgs.playerctl;
      mkBindEx = mod: keys: cmd: extras: {
        inherit
          mod
          keys
          cmd
          extras
          ;
      };
      mkBind =
        mod: keys: cmd:
        mkBindEx mod keys cmd { };
      modKey = "SUPER";
      useWhenLocked = {
        locked = true;
      };
    in
    {
      key = "desktop-constants";

      options.desktopConstants.keyboard = {
        xkb = {
          layout = lib.mkOption {
            type = lib.types.str;
            default = "us,us,us";
            description = "Comma-separated XKB keyboard layouts.";
          };
          variant = lib.mkOption {
            type = lib.types.str;
            default = "intl,workman-intl,colemak_dh";
            description = "Comma-separated XKB keyboard layout variants.";
          };
          options = lib.mkOption {
            type = lib.types.str;
            default = "ctrl:nocaps,caps:ctrl_shifted_capslock,grp:win_space_toggle";
            description = "Comma-separated XKB options.";
          };
        };
        repeatDelay = lib.mkOption {
          type = lib.types.int;
          default = 250;
          description = "Key repeat delay in milliseconds.";
        };
        repeatRate = lib.mkOption {
          type = lib.types.int;
          default = 25;
          description = "Key repeat rate in characters per second.";
        };
        binds = lib.mkOption {
          type = lib.types.listOf bindType;
          default = [
            # General
            (mkBind modKey [ "Return" ] terminal)
            (mkBind modKey [ "ALT" "Return" ] (defaultApp "x-scheme-handler/terminal"))
            (mkBind modKey [ "B" ] firefox)
            (mkBind modKey [ "ALT" "B" ] (defaultApp "x-scheme-handler/https"))
            (mkBind modKey [ "D" ] menu)
            (mkBind modKey [ "S" ] steam)
            (mkBind modKey [ "T" ] telegram)
            (mkBind modKey [ "E" ] (defaultApp "text/plain"))
            # Volume
            (mkBindEx "" [
              "XF86AudioRaiseVolume"
            ] "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.0" useWhenLocked)
            (mkBindEx "" [
              "XF86AudioLowerVolume"
            ] "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 0.1-" useWhenLocked)
            (mkBindEx "" [ "XF86AudioMute" ] "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle" useWhenLocked)
            (mkBindEx "SHIFT" [
              "XF86AudioMute"
            ] "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle" useWhenLocked)
            (mkBindEx "" [ "XF86AudioMicMute" ] "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle" useWhenLocked)
            # Player
            (mkBindEx "" [ "XF86AudioPlay" ] "${playerctl} play-pause" useWhenLocked)
            (mkBindEx "" [ "XF86AudioStop" ] "${playerctl} stop" useWhenLocked)
            (mkBindEx "" [ "XF86AudioPrev" ] "${playerctl} previous" useWhenLocked)
            (mkBindEx "" [ "XF86AudioNext" ] "${playerctl} next" useWhenLocked)
            (mkBindEx "ALT" [ "XF86AudioNext" ] "${playerctl}d shift" useWhenLocked)
            (mkBindEx "ALT" [ "XF86AudioPrev" ] "${playerctl}d unshift" useWhenLocked)
          ];
          description = "Shared WM/DE keybindings consumed by Niri, Hyprland, and Plasma.";
        };
      };
    };
}
