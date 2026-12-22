{ self, ... }:
{
  flake.modules.nixos.sunyata =
    { config, ... }:
    let
      mkLuksXfs = size: name: mountpoint: {
        inherit size;
        content = {
          type = "luks";
          inherit name;
          extraOpenArgs = [ ];
          settings.allowDiscards = true;
          content = {
            type = "filesystem";
            format = "xfs";
            inherit mountpoint;
            mountOptions = [
              "defaults"
              "noatime"
              "nodiratime"
              "logbufs=8"
              "logbsize=256k"
            ];
          };
        };
      };
    in
    {
      imports = with self.modules.nixos; [
        disko
      ];

      disko.devices = {
        disk = {
          main = {
            device = "/dev/nvme0n1";
            type = "disk";
            content = {
              type = "gpt";
              partitions = {
                esp = {
                  name = "ESP";
                  size = "1024M";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot";
                    mountOptions = [
                      "fmask=0077"
                      "dmask=0077"
                      "noatime"
                      "defaults"
                    ];
                  };
                };
                persist = mkLuksXfs "100%" "cryptPersist" config.systemConstants.persistDir;
                store = mkLuksXfs "200G" "cryptStore" "/nix";
              };
            };
          };
          bunk = {
            type = "disk";
            device = "/dev/sda";
            content = {
              type = "gpt";
              partitions = {
                misc = {
                  size = "50G";
                  content = {
                    type = "filesystem";
                    format = "ext4";
                  };
                };
                data = {
                  size = "100%";
                  content = {
                    type = "filesystem";
                    format = "xfs";
                    mountpoint = "/data";
                    mountOptions = [
                      "noatime"
                      "rw"
                    ];
                  };
                };
              };
            };
          };
        };
        nodev."/" = {
          fsType = "tmpfs";
          mountOptions = [
            "mode=755"
            "size=8G"
            "noatime"
            "defaults"
          ];
        };
      };
    };
}
