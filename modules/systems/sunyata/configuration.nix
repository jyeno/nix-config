{ self, ... }:
{
  flake.nixosConfigurations = self.lib.mkNixos "x86_64-linux" "sunyata";

  flake.modules.nixos.sunyata =
    {
      pkgs,
      config,
      modulesPath,
      ...
    }:
    {
      imports =
        with self.modules.nixos;
        [
          system-desktop
          virtualisation
          impermanence
          secrets
          iwd
          stylix-jyeno
          nyx
          lowlatency

          jyeno-desktop

          services-podman
          services-glance
          services-tailscale
          services-syncthing
          services-sunshine
          services-coolercontrol
          # services-wivrn

          desktop-amd
          desktop-wlr
          # desktop-chromium
          desktop-niri
          # desktop-hyprland
          desktop-plasma

          gaming-general
          gaming-steam
          gaming-gamescope
          gaming-lact
          gaming-dlmod-manager
        ]
        ++ [
          (modulesPath + "/installer/scan/not-detected.nix")
        ];

      fileSystems."${config.systemConstants.persistDir}".neededForBoot = true;
      networking = {
        hostName = "sunyata";
        useDHCP = false;
      };
      services.libinput = {
        enable = true;
        mouse.accelProfile = "flat";
      };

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
          kernelModules = [
            "dm-snapshot"
            "amdgpu"
          ];
        };
        kernelPackages = pkgs.linuxPackages_cachyos-lto-znver4;
        kernelModules = [
          "kvm-amd"
          "amdgpu"
          "ntsync"
        ];
        kernelParams = [
          "quiet"
          "clearcpuid=umip"
          "pcie_aspm=off"
          "amdgpu.gpu_recovery=1"
          "amdgpu.runpm=0"
        ];
        extraModulePackages = [ ];
        # allows building aarch64 locally
        binfmt.emulatedSystems = [ "aarch64-linux" ];
      };

      swapDevices = [ ];

      hardware.cpu.amd.updateMicrocode = true;
    };
}
