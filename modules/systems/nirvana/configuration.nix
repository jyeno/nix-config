{ inputs, self, ... }:
{
  flake.nixosConfigurations = self.lib.mkNixos "aarch64-linux" "nirvana";

  flake.modules.nixos.nirvana =
    {
      pkgs,
      modulesPath,
      ...
    }:
    {
      imports =
        with self.modules.nixos;
        [
          system-cli

          jyeno

          services-podman
          services-jellyfin
          services-tailscale
          services-syncthing-hub

          gaming-xonotic-server
        ]
        ++ [
          (modulesPath + "/profiles/qemu-guest.nix")
        ];
      boot = {
        initrd = {
          availableKernelModules = [
            "xhci_pci"
            "usbhid"
            "virtio_pci"
            "virtio_scsi"
          ];
          kernelModules = [ ];
        };
        kernelPackages = pkgs.linuxPackages;
        kernelParams = [ "net.ifnames=0" ];
        extraModulePackages = [ ];
        tmp = {
          useTmpfs = true;
          tmpfsSize = "8G";
        };
      };

      time.timeZone = "America/Sao_Paulo";
      documentation.enable = false;
      security.sudo.wheelNeedsPassword = false;

      services = {
        tailscale = {
          useRoutingFeatures = "both";
          # Keep WireGuard UDP inside nirvana's already-open 25500-25600 Oracle VCN range for direct P2P
          port = 25541;
        };
        fail2ban = {
          enable = true;
          bantime-increment.enable = true;
        };
      };

      fileSystems = {
        "/" = {
          device = "/dev/disk/by-uuid/2ba400bb-3ec6-43a3-9661-0f2e5d109368";
          fsType = "xfs";
        };
        "/boot" = {
          device = "/dev/disk/by-uuid/A77B-82BC";
          fsType = "vfat";
          options = [
            "defaults"
            "nodev"
            "noexec"
            "nosuid"
            "dmask=0077"
            "fmask=0077"
          ];
        };
      };

      nixpkgs.overlays = [
        (_final: _prev: {
          x86 = import inputs.nixpkgs {
            system = "x86_64-linux";
            config.allowUnfree = true;
          };
        })
      ];
    };
}
