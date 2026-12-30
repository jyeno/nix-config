{ self, ... }:
{
  flake.nixosConfigurations = self.lib.mkNixos "x86_64-linux" "marga";

  flake.modules.nixos.marga =
    {
      config,
      modulesPath,
      pkgs,
      ...
    }:
    {
      imports =
        with self.modules.nixos;
        [
          system-desktop
          impermanence
          secrets
          # iwd
          stylix-jyeno
          nyx

          jyeno-desktop

          services-glance
          services-tlp
          services-tailscale
          services-syncthing
          services-minidlna

          # desktop-nvidia
          desktop-plasma

          gaming-general
          gaming-steam
          # desktop-niri
        ]
        ++ [
          (modulesPath + "/installer/scan/not-detected.nix")
        ];

      boot = {
        initrd = {
          availableKernelModules = [
            "nvme"
            "xhci_pci"
            "ahci"
            "usb_storage"
            "usbhid"
            "sd_mod"
          ];
          kernelModules = [ "dm-snapshot" ];
        };
        kernelPackages = pkgs.linuxPackages_cachyos;
        kernelModules = [ "kvm-amd" ];
        extraModulePackages = [ ];
        # allows building aarch64 locally
        binfmt.emulatedSystems = [ "aarch64-linux" ];
      };

      fileSystems = {
        "/data" = {
          device = "/dev/sda4";
          fsType = "ext4";
          options = [
            "noatime"
            "rw"
            "noexec"
          ];
        };

        "${config.systemConstants.persistDir}".neededForBoot = true;
        "${config.systemConstants.persistDir}/home".neededForBoot = true;
      };
      networking = {
        hostName = "marga";
        useDHCP = false;
        networkmanager.enable = true;
      };
      services.btrfs.autoScrub.enable = true;

      hardware = {
        cpu.amd.updateMicrocode = true;
        nvidia.prime = {
          amdgpuBusId = "PCI:5:0:0";
          nvidiaBusId = "PCI:1:0:0";
        };
      };
    };
}
