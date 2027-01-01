{ self, ... }:
let
  mkPersonalSyncthing = isHub: {
    imports = [ self.modules.nixos.services-syncthing-mesh ];

    services.syncthingMesh = {
      inherit isHub;
      hubName = "nirvana";
      hubDomain = "nirvana.jyeno.cc";
      hubPort = 25580;

      # Fill in each host's Device ID after first boot:
      #   syncthing --config=~/.config/syncthing --data=~/.local/state/syncthing device-id
      deviceIds = {
        nirvana = "KVEZMN3-QCC25Y7-O77GIST-4ASJMCH-HUETXEL-KQ43ABC-NFZJL3U-P6ZFVAJ";
        sunyata = "XHIDQLB-E3MQ5OS-NFRODIX-LMIUBVV-OGQLFX7-I76QNXA-AVKZK3Z-VFFZKAX";
        marga = "3GPO7MR-ELXNX4M-5LOQ6D4-V4AXYQ7-JQPGQIT-CNRDFL4-3LHTSIZ-SJ2H6QP";
        samsara = "TNTULLV-IT7WRI6-IP6UELI-KNFQD7R-B32UY5T-LI2HNUX-UOY4RYA-RWEHPQH";
      };

      syncedDirs = {
        eden = {
          label = "Eden (Switch)";
          homePath = ".local/share/eden";
          serverPath = "sync/eden";
          hosts = [
            "nirvana"
            "sunyata"
            "marga"
          ];
          ignorePatterns = [
            "/shader"
            "/cache"
            "/log"
            "*.log"
            "*.tmp"
            "*.lock"
          ];
        };
        azahar = {
          label = "Azahar (3DS)";
          homePath = ".local/share/azahar-emu";
          serverPath = "sync/azahar";
          hosts = [
            "nirvana"
            "sunyata"
            "marga"
          ];
          ignorePatterns = [
            "/shaders"
            "/log"
            "*.log"
            "*.tmp"
            "*.lock"
          ];
        };
        mhgu-recomp = {
          label = "MHGU Recomp (Saves)";
          homePath = ".local/share/MHGURecomp/save";
          serverPath = "sync/mhgu-recomp";
          hosts = [
            "nirvana"
            "sunyata"
            "marga"
          ];
          ignorePatterns = [
            "*.tmp"
            "*.lock"
          ];
        };
        web = {
          label = "Web";
          homePath = "web";
          serverPath = "sync/web";
          ignorePatterns = [
            "*.tmp"
            ".DS_Store"
          ];
        };
        music = {
          label = "Music";
          homePath = "music";
          serverPath = "sync/music";
          versioning = false;
          ignorePatterns = [
            "*.tmp"
            "*.part"
            ".DS_Store"
            "Thumbs.db"
            "(?d).thumbnails"
            "(?d).nomedia"
          ];
        };
        games = {
          label = "Games";
          homePath = "games";
          serverPath = "sync/games";
          versioning = false;
          hosts = [
            "nirvana"
            "sunyata"
            "marga"
          ];
          ignorePatterns = [
            "*.tmp"
            "*.part"
            ".DS_Store"
            "Thumbs.db"
          ];
        };
      };
    };
  };
in
{
  flake.modules.nixos = {
    services-syncthing = mkPersonalSyncthing false;
    services-syncthing-hub = mkPersonalSyncthing true;
  };
}
