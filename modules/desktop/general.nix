{
  flake.modules.nixos.desktop-general =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      services.xserver = lib.mkDefault {
        enable = true;
        # Keep workman-intl as the system xkb layout for console.useXkbConfig and display manager login
        xkb = {
          layout = "us";
          variant = "workman-intl";
        };
      };
      services.displayManager =
        lib.mkIf
          (
            config.services.displayManager.sddm.enable == false
            && config.services.displayManager.gdm.enable == false
          )
          {
            lemurs.enable = true;
          };
      programs.obs-studio = {
        enable = true;
        plugins = with pkgs.obs-studio-plugins; [
          obs-backgroundremoval
          obs-pipewire-audio-capture
          obs-source-clone
          obs-vkcapture
        ];
      };

      environment.systemPackages = with pkgs; [
        lsfg-vk
        lsfg-vk-ui
      ];
    };

  flake.modules.homeManager.desktop-general =
    {
      config,
      lib,
      ...
    }:
    {
      xdg = {
        userDirs = {
          enable = true;
          createDirectories = true;
          setSessionVariables = false;
          music = "${config.home.homeDirectory}/music";
        };
        mimeApps = {
          enable = true;
          defaultApplications = {
            "text/html" = "firefox.desktop";
            "x-scheme-handler/http" = "firefox.desktop";
            "x-scheme-handler/https" = "firefox.desktop";
            "x-scheme-handler/about" = "firefox.desktop";
            "x-scheme-handler/unknown" = "firefox.desktop";
            "application/xhtml+xml" = "firefox.desktop";
            "x-scheme-handler/terminal" = "com.mitchellh.ghostty.desktop";
            "application/pdf" = "org.pwmt.zathura.desktop";
            "text/plain" = "nvim.desktop";
            "image/png" = "imv.desktop";
            "image/jpeg" = "imv.desktop";
            "image/gif" = "imv.desktop";
            "image/webp" = "imv.desktop";
            "image/bmp" = "imv.desktop";
            "image/svg+xml" = "imv.desktop";
            "video/mp4" = "mpv.desktop";
            "video/x-matroska" = "mpv.desktop";
            "video/webm" = "mpv.desktop";
            "audio/mpeg" = "mpv.desktop";
            "audio/flac" = "mpv.desktop";
            "audio/ogg" = "mpv.desktop";
          };
        };
      };

      programs = {
        imv.enable = lib.mkDefault true;
        zathura = lib.mkDefault {
          enable = true;
          options = {
            selection-clipboard = "clipboard";
            recolor = true;
          };
        };
      };

      services.flameshot = {
        enable = true;
        settings.General = {
          showDesktopNotification = false;
          showStartupLaunchMessage = false;
          autoCloseIdleDaemon = true;
          disabledTrayIcon = true;
          saveLastRegion = true;
        };
      };
    };
}
