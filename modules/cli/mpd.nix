{
  flake.modules.homeManager.cli-mpd =
    {
      config,
      ...
    }:
    {
      # ~/music is persisted & synced by services-syncthing

      services.mpd = {
        enable = true;
        musicDirectory = "${config.home.homeDirectory}/music";
        playlistDirectory = "${config.home.homeDirectory}/music/playlists";
        extraConfig = ''
          auto_update "yes"
          audio_output {
            type "pipewire"
            name "My PipeWire Output"
          }
        '';
      };

      programs.ncmpcpp = {
        enable = true;
        bindings = [
          {
            key = "j";
            command = "scroll_down";
          }
          {
            key = "k";
            command = "scroll_up";
          }
          {
            key = "J";
            command = [
              "select_item"
              "scroll_down"
            ];
          }
          {
            key = "K";
            command = [
              "select_item"
              "scroll_up"
            ];
          }
        ];
      };
    };
}
