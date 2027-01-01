{ inputs, self, ... }:
{
  # Modules to help you handle persistent state on systems with ephemeral root storage
  # https://github.com/nix-community/impermanence
  flake-file.inputs.impermanence = {
    url = "github:nix-community/impermanence";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # convenience functions to set persistence settings only if impermanence module was imported
  flake.lib = {
    mkIfPersistence =
      config: settings:
      if config ? home then
        (if config.home ? persistence then settings else { })
      else
        (if config.environment ? persistence then settings else { });

    mkHomePersistence =
      {
        directories ? [ ],
        files ? [ ],
      }:
      { config, ... }:
      {
        home = self.lib.mkIfPersistence config {
          persistence."${config.systemConstants.persistDir}" = {
            inherit directories files;
          };
        };
      };

    privateDir = directory: {
      inherit directory;
      mode = "0700";
    };
  };

  flake.modules.nixos.impermanence =
    { config, lib, ... }:
    let
      inherit (config.systemConstants) persistDir;
    in
    {
      imports = [
        inputs.impermanence.nixosModules.impermanence
      ];

      home-manager.sharedModules = [
        (self.lib.mkHomePersistence {
          directories = [ ".cache/nix" ];
        })
        {
          # Age out unpersisted ~/.cache files on tmpfs roots without touching persisted bind mounts
          systemd.user.tmpfiles.rules = [ "e %h/.cache - - - 7d" ];
        }
      ];

      environment.persistence."${persistDir}" = {
        hideMounts = true;
        directories = [
          "/etc/ssh/"
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          "/var/lib/AccountsService"
        ]
        ++ lib.optionals config.networking.networkmanager.enable [
          "/etc/NetworkManager/system-connections"
        ]
        ++ lib.optionals config.services.tailscale.enable [
          "/var/lib/tailscale"
        ]
        ++ lib.optionals config.networking.wireless.iwd.enable [
          "/var/lib/iwd"
        ]
        ++ lib.optionals config.hardware.bluetooth.enable [
          "/var/lib/bluetooth"
        ]
        ++ lib.optionals config.virtualisation.libvirtd.enable [
          "/var/lib/libvirt"
        ];
        files = [
          "/etc/machine-id"
          "/etc/adjtime"
        ];
      };

      programs.fuse.userAllowOther = true;

      system.activationScripts.persistent-dirs.text =
        let
          mkHomePersist =
            user:
            lib.optionalString user.createHome ''
              mkdir -p ${persistDir}/${user.home}
              chown ${user.name}:${user.group} ${persistDir}/${user.home}
              chmod ${user.homeMode} ${persistDir}/${user.home}
            '';
          users = lib.attrValues config.users.users;
        in
        lib.concatLines (map mkHomePersist users);
    };
}
