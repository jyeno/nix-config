{ self, ... }:
{
  flake.nixosConfigurations = self.lib.mkNixos "aarch64-linux" "anatta";

  flake.modules.nixos.anatta =
    {
      lib,
      modulesPath,
      pkgs,
      ...
    }:
    {
      imports =
        with self.modules.nixos;
        [
          system-cli

          jyeno

          iwd
          services-bluetooth
          services-tailscale

          zram
          anatta-emustation
        ]
        ++ [
          (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
        ];

      # Trim heavy editor/dev stack and nix-index DB on 1 GB RAM / SD card; plain neovim from cli-tools stays available
      home-manager.users.jyeno.programs = {
        nvf.enable = false;
        nix-index.enable = false;
        nix-index-database.comma.enable = false;
      };

      # Tune Nix for 1 GB RAM and SD card longevity
      nix = {
        optimise.automatic = false;
        settings = {
          download-buffer-size = 64 * 1024 * 1024;
          max-jobs = 1;
          cores = 2;
        };
      };

      # Memory management for 1 GB RAM
      zramSwap = {
        memoryPercent = 150;
        algorithm = "zstd";
      };
      services.earlyoom.enable = true;

      # Keep journal logs in RAM to reduce SD card wear
      services.journald.settings.Journal = {
        Storage = "volatile";
        RuntimeMaxUse = "32M";
      };

      # Use the Pi's hardware watchdog to auto-recover on hangs
      systemd.settings.Manager = {
        RuntimeWatchdogSec = "15s";
        RebootWatchdogSec = "2m";
      };

      # GPU / framebuffer
      boot.supportedFilesystems.zfs = lib.mkForce false;

      # Bootloader (Pi firmware loads U-Boot, which reads the extlinux config
      # populated by sd-image-aarch64)
      boot = {
        initrd.availableKernelModules = [
          "usbhid"
          "usb_storage"
        ];
        kernelModules = [ "vc4" ];
        kernel.sysctl = {
          "vm.swappiness" = 180;
          "vm.watermark_boost_factor" = 0;
          "vm.page-cluster" = 0;
        };
        # system-cli enables systemd-boot (EFI); the Pi is not EFI, boot via extlinux instead
        loader = {
          systemd-boot.enable = false;
          efi.canTouchEfiVariables = false;
          generic-extlinux-compatible = {
            enable = true;
            configurationLimit = 5;
          };
        };

        # LTS kernel for better RPi3 stability and cache hits
        kernelPackages = pkgs.linuxPackages;
      };

      powerManagement.cpuFreqGovernor = "ondemand";

      # Filesystem (adjust if needed)
      fileSystems."/" = {
        device = "/dev/disk/by-label/NIXOS_SD";
        fsType = "ext4";
        options = [ "noatime" ];
      };

      # Enable firmware (important for WiFi, etc.)
      hardware.enableRedistributableFirmware = true;

      # Networking (iwd manages wlan0; dhcpcd manages wired eth0)
      networking = {
        hostName = "anatta";
        useDHCP = false;
        interfaces.eth0.useDHCP = true;
        # Keep LAN SSH reachable on the RPi3 even before Tailscale is authenticated
        firewall.allowedTCPPorts = [ 22 ];
        # Avoid hitting closed 127.0.0.1 inherited from networking.nix; let DHCP/iwd/Tailscale manage DNS
        nameservers = [ ];
        usePredictableInterfaceNames = false;
      };

      # Allow sudo for wheel
      security.sudo.wheelNeedsPassword = false;
      # Reduce size
      documentation.enable = false;

      sdImage.compressImage = false;
    };
}
