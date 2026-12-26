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

      services.mpd-mpris.enable = true;

      programs.rmpc.enable = true;
    };
}
