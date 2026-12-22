{ self, ... }:
{
  flake.modules.nixos.marga =
    { config, ... }:
    let
      inherit (config.systemConstants) persistDir;
      mkBtrfsSubvol = subvol: mountpoint: {
        mountOptions = [
          "subvol=${subvol}"
          "compress=zstd"
          "noatime"
        ];
        inherit mountpoint;
      };
    in
    {
      imports = with self.modules.nixos; [
        disko
      ];

      disko.devices = {
        disk.main = {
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
              luks = {
                size = "100%";
                content = {
                  type = "luks";
                  name = "crypted";
                  extraOpenArgs = [ ];
                  settings.allowDiscards = true;
                  content = {
                    type = "lvm_pv";
                    vg = "Neast";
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
            "size=2G"
            "noatime"
            "defaults"
          ];
        };
        lvm_vg.Neast = {
          type = "lvm_vg";
          lvs = {
            store = {
              size = "20%FREE";
              content = {
                type = "filesystem";
                format = "xfs";
                mountpoint = "/nix";
                mountOptions = [
                  "defaults"
                  "noatime"
                ];
              };
            };
            sys = {
              size = "20%FREE";
              content = {
                type = "btrfs";
                extraArgs = [ "-f" ];
                subvolumes = {
                  "${persistDir}" = mkBtrfsSubvol "persist" persistDir;
                  "/home" = mkBtrfsSubvol "home" "${persistDir}/home";
                  "/games" = mkBtrfsSubvol "games" "/home/games";
                  "/build" = mkBtrfsSubvol "build" "/home/build";
                };
              };
            };
          };
        };
      };
    };
}
