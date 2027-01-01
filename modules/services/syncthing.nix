{ self, ... }:
{
  flake.modules.nixos.services-syncthing-mesh =
    { config, lib, ... }:
    let
      cfg = config.services.syncthingMesh;
      syncHome = "/home/${cfg.user}";
      inherit (config.networking) hostName;

      dirType = lib.types.submodule {
        options = {
          label = lib.mkOption {
            type = lib.types.str;
            description = "Human-readable Syncthing folder label.";
          };
          homePath = lib.mkOption {
            type = lib.types.str;
            description = "Folder path relative to the user's home directory on clients.";
          };
          serverPath = lib.mkOption {
            type = lib.types.str;
            description = "Folder path relative to the user's home directory on the hub.";
          };
          hosts = lib.mkOption {
            type = lib.types.nullOr (lib.types.listOf lib.types.str);
            default = null;
            description = "Restrict folder to these hostnames (null shares with all peers).";
          };
          versioning = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Enable 30-day staggered file versioning on the hub.";
          };
          ignorePatterns = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Syncthing .stignore patterns for this folder.";
          };
        };
      };

      hubAddresses = [
        "quic://${cfg.hubName}:${toString cfg.hubPort}"
        "tcp://${cfg.hubName}:${toString cfg.hubPort}"
      ]
      ++ lib.optionals (cfg.hubDomain != null) [
        "quic://${cfg.hubDomain}:${toString cfg.hubPort}"
        "tcp://${cfg.hubDomain}:${toString cfg.hubPort}"
      ]
      ++ [ "dynamic" ];

      peerIds = lib.filterAttrs (name: id: id != "" && name != hostName) cfg.deviceIds;
      peerNames = builtins.attrNames peerIds;

      devices = lib.mapAttrs (name: id: {
        inherit id;
        addresses =
          if name == cfg.hubName then
            hubAddresses
          else
            [
              "quic://${name}:22000"
              "tcp://${name}:22000"
              "dynamic"
            ];
      }) peerIds;

      hostDirs = lib.filterAttrs (
        _: dir: dir.hosts == null || builtins.elem hostName dir.hosts
      ) cfg.syncedDirs;

      folders = lib.mapAttrs (
        id: dir:
        {
          inherit id;
          inherit (dir) label ignorePatterns;
          path = "${syncHome}/${if cfg.isHub then dir.serverPath else dir.homePath}";
          devices =
            if dir.hosts != null then lib.filter (p: builtins.elem p dir.hosts) peerNames else peerNames;
        }
        // lib.optionalAttrs (cfg.isHub && dir.versioning) {
          # Keep 30 days of staggered file history on the hub to protect saves & configs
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
      options.services.syncthingMesh = {
        isHub = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run this host as the always-on Syncthing hub.";
        };
        user = lib.mkOption {
          type = lib.types.str;
          default = config.systemConstants.mainUser;
          description = "User running Syncthing and owning synced folders.";
        };
        group = lib.mkOption {
          type = lib.types.str;
          default = "users";
          description = "Group owning synced folders.";
        };
        hubName = lib.mkOption {
          type = lib.types.str;
          default = "hub";
          description = "Hostname of the central Syncthing hub peer.";
        };
        hubDomain = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public DNS name of the central Syncthing hub.";
        };
        hubPort = lib.mkOption {
          type = lib.types.port;
          default = 22000;
          description = "TCP/QUIC listen port on the hub.";
        };
        deviceIds = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          description = "Map of hostname to Syncthing Device ID.";
        };
        syncedDirs = lib.mkOption {
          type = lib.types.attrsOf dirType;
          default = { };
          description = "Map of folder ID to synced folder configuration.";
        };
      };

      config = {
        home-manager.sharedModules = [
          (
            { config, ... }:
            lib.mkIf (!cfg.isHub) {
              home = self.lib.mkIfPersistence config {
                persistence."${config.systemConstants.persistDir}".directories = [
                  (self.lib.privateDir ".config/syncthing")
                  ".local/state/syncthing"
                ]
                ++ lib.mapAttrsToList (_: dir: dir.homePath) hostDirs;
              };
            }
          )
        ];

        systemd.tmpfiles.rules =
          lib.optional cfg.isHub "d ${syncHome}/sync 0755 ${cfg.user} ${cfg.group} -"
          ++ map (p: "d ${p} 0755 ${cfg.user} ${cfg.group} -") folderPaths;

        services.syncthing = {
          enable = true;
          inherit (cfg) user group;
          dataDir = syncHome;
          configDir = "${syncHome}/.config/syncthing";
          databaseDir = "${syncHome}/.local/state/syncthing";
          guiAddress = "127.0.0.1:8384";
          openDefaultPorts = !cfg.isHub;
          overrideDevices = peerIds != { };
          overrideFolders = true;

          settings = {
            inherit devices folders;
            options = {
              urAccepted = -1;
              # Keep IPs off public global discovery & third-party relays
              globalAnnounceEnabled = false;
              relaysEnabled = false;
              localAnnounceEnabled = !cfg.isHub;
            }
            // lib.optionalAttrs cfg.isHub {
              listenAddresses = [
                "tcp://:${toString cfg.hubPort}"
                "quic://:${toString cfg.hubPort}"
              ];
            };
          };
        };
      };
    };
}
