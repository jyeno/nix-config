{
  flake.modules.homeManager.cli-players =
    { lib, pkgs, ... }:
    {
      xdg.mimeApps = {
        enable = lib.mkDefault true;
        defaultApplications = lib.mapAttrs (_: lib.mkDefault) {
          "video/mp4" = "mpv.desktop";
          "video/x-matroska" = "mpv.desktop";
          "video/webm" = "mpv.desktop";
          "audio/mpeg" = "mpv.desktop";
          "audio/flac" = "mpv.desktop";
          "audio/ogg" = "mpv.desktop";
        };
      };

      programs = {
        yt-dlp = {
          enable = true;
          settings = {
            embed-thumbnail = true;
            embed-subs = true;
            sub-langs = "all";
            yes-playlist = true;
            downloader = "aria2c";
            downloader-args = "aria2c:'-c -x8 -s8 -k1M'";
          };
        };
        mpv = {
          enable = true;
          config = {
            vo = "gpu-next";
            hwdec = "auto-safe";
            save-position-on-quit = true;
            keep-open = true;
          };
          scripts = with pkgs.mpvScripts; [
            mpris
          ];
        };
      };
      services.playerctld.enable = true;
    };
}
