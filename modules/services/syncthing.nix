{ self, lib, ... }:
let
  syncUser = "jyeno";
  syncGroup = "users";
  syncHome = "/home/${syncUser}";
  hubPort = 25580;

  # Fill in each host's Device ID after first boot:
  #   syncthing --config=/home/jyeno/.config/syncthing --data=/home/jyeno/.local/state/syncthing device-id
  # Leaving a host empty keeps it safely omitted until you populate it.
  deviceIds = {
    nirvana = "KVEZMN3-QCC25Y7-O77GIST-4ASJMCH-HUETXEL-KQ43ABC-NFZJL3U-P6ZFVAJ";
    sunyata = "XHIDQLB-E3MQ5OS-NFRODIX-LMIUBVV-OGQLFX7-I76QNXA-AVKZK3Z-VFFZKAX";
    marga = "3GPO7MR-ELXNX4M-5LOQ6D4-V4AXYQ7-JQPGQIT-CNRDFL4-3LHTSIZ-SJ2H6QP";
    samsara = "TNTULLV-IT7WRI6-IP6UELI-KNFQD7R-B32UY5T-LI2HNUX-UOY4RYA-RWEHPQH";
  };

  # Optional: paste nirvana's Tailscale IPv4 (`tailscale ip -4` on nirvana) to
  # prioritize direct Tailscale routing even when local DNS (blocky) doesn't resolve MagicDNS.
  nirvanaTailscaleIp = "";

  # Single source of truth for synced folders across nirvana (hub), sunyata, marga, and samsara.
  # Adding an entry here automatically configures Syncthing on matching hosts AND
  # impermanence persistence on ephemeral-root hosts (sunyata/marga).
  # Set `hosts` to restrict a folder to specific devices (omitting `hosts` shares with all peers).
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

  nirvanaAddresses =
    lib.optionals (nirvanaTailscaleIp != "") [
      "quic://${nirvanaTailscaleIp}:${toString hubPort}"
      "tcp://${nirvanaTailscaleIp}:${toString hubPort}"
    ]
    ++ [
      "quic://nirvana:${toString hubPort}"
      "tcp://nirvana:${toString hubPort}"
      "quic://nirvana.jyeno.cc:${toString hubPort}"
      "tcp://nirvana.jyeno.cc:${toString hubPort}"
      "dynamic"
    ];

  mkSyncthing =
    isHub:
    { config, ... }:
    let
      inherit (config.networking) hostName;

      peerIds = lib.filterAttrs (name: id: id != "" && name != hostName) deviceIds;
      peerNames = builtins.attrNames peerIds;

      devices = lib.mapAttrs (name: id: {
        inherit id;
        addresses =
          if name == "nirvana" then
            nirvanaAddresses
          else
            [
              "quic://${name}:22000"
              "tcp://${name}:22000"
              "dynamic"
            ];
      }) peerIds;

      hostDirs = lib.filterAttrs (_: dir: !(dir ? hosts) || builtins.elem hostName dir.hosts) syncedDirs;

      folders = lib.mapAttrs (
        id: dir:
        {
          inherit id;
          inherit (dir) label ignorePatterns;
          path = "${syncHome}/${if isHub then dir.serverPath else dir.homePath}";
          devices = if dir ? hosts then lib.filter (p: builtins.elem p dir.hosts) peerNames else peerNames;
        }
        // lib.optionalAttrs (isHub && (dir.versioning or true)) {
          # Keep 30 days of staggered file history on the VPS hub to protect saves & configs
          versioning = {
            type = "staggered";
            params = {
              cleanInterval = "3600";
              maxAge = "2592000";
            };
          };
        }
      ) hostDirs;

      folderPaths = lib.mapAttrsToList (_: f: f.path) folders;
    in
    {
      home-manager.sharedModules = lib.optionals (!isHub) [
        (self.lib.mkHomePersistence {
          directories = [
            (self.lib.privateDir ".config/syncthing")
            ".local/state/syncthing"
          ]
          ++ lib.mapAttrsToList (_: dir: dir.homePath) hostDirs;
        })
      ];

      systemd.tmpfiles.rules =
        lib.optional isHub "d ${syncHome}/sync 0755 ${syncUser} ${syncGroup} -"
        ++ map (p: "d ${p} 0755 ${syncUser} ${syncGroup} -") folderPaths;

      services.syncthing = {
        enable = true;
        user = syncUser;
        group = syncGroup;
        dataDir = syncHome;
        configDir = "${syncHome}/.config/syncthing";
        databaseDir = "${syncHome}/.local/state/syncthing";
        guiAddress = "127.0.0.1:8384";
        openDefaultPorts = !isHub;
        overrideDevices = peerIds != { };
        overrideFolders = true;

        settings = {
          inherit devices folders;
          options = {
            urAccepted = -1;
            # Keep IPs off public global discovery & third-party relays (sync directly via nirvana:25580, Tailscale, and LAN)
            globalAnnounceEnabled = false;
            relaysEnabled = false;
            localAnnounceEnabled = !isHub;
          }
          // lib.optionalAttrs isHub {
            # Binds on both public IP and tailscale0 with Syncthing's built-in mTLS
            listenAddresses = [
              "tcp://:${toString hubPort}"
              "quic://:${toString hubPort}"
            ];
          };
        };
      };
    };
in
{
  flake.modules.nixos = {
    services-syncthing = mkSyncthing false;
    services-syncthing-hub = mkSyncthing true;
  };
}
