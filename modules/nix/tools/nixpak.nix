{ inputs, ... }:
{
  # Declarative bubblewrap + xdg-dbus-proxy sandboxing for Nix packages
  # https://github.com/nixpak/nixpak
  flake-file.inputs.nixpak = {
    url = "github:nixpak/nixpak";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.lib = {
    mkNixPak =
      pkgs:
      inputs.nixpak.lib.nixpak {
        inherit (pkgs) lib;
        inherit pkgs;
      };

    # Reusable Wayland + PipeWire + GPU + XDG portal GUI sandbox preset
    mkSandboxedGui =
      pkgs: appModule:
      let
        mkNixPak = inputs.nixpak.lib.nixpak {
          inherit (pkgs) lib;
          inherit pkgs;
        };
      in
      (mkNixPak {
        config =
          {
            config,
            lib,
            sloth,
            ...
          }:
          {
            imports = [ appModule ];

            gpu.enable = lib.mkDefault true;
            fonts.enable = lib.mkDefault true;
            locale.enable = lib.mkDefault true;
            timeZone.enable = lib.mkDefault true;
            etc.sslCertificates.enable = lib.mkDefault true;

            dbus = {
              system.enable = lib.mkDefault false;
              policies = {
                "${config.flatpak.appId}" = "own";
                "${config.flatpak.appId}.*" = "own";
                "org.freedesktop.DBus" = "talk";
                "org.freedesktop.portal.*" = "talk";
                "org.freedesktop.Notifications" = "talk";
                "org.freedesktop.ScreenSaver" = "talk";
                "org.kde.StatusNotifierWatcher" = "talk";
                "org.a11y.Bus" = "talk";
                "ca.desrt.dconf" = "talk";
              };
            };

            bubblewrap = {
              network = lib.mkDefault true;
              sockets = {
                wayland = lib.mkDefault true;
                pipewire = lib.mkDefault true;
                pulse = lib.mkDefault true;
                x11 = lib.mkDefault false;
              };
              bind = {
                rw = [
                  [
                    (sloth.mkdir sloth.appCacheDir)
                    sloth.xdgCacheHome
                  ]
                  [
                    (sloth.mkdir (sloth.concat' sloth.appCacheDir "/tmp"))
                    "/tmp"
                  ]
                  (sloth.concat' sloth.runtimeDir "/at-spi/bus")
                  (sloth.concat' sloth.runtimeDir "/dconf")
                  [
                    (sloth.concat' sloth.runtimeDir "/doc/by-app/${config.flatpak.appId}")
                    (sloth.concat' sloth.runtimeDir "/doc")
                  ]
                ];
                ro = [
                  "/sys/bus/pci"
                  "/sys/class/drm"
                  "/run/current-system/sw/share/icons"
                  (sloth.concat' sloth.xdgDataHome "/icons")
                  (sloth.concat' sloth.xdgConfigHome "/gtk-2.0")
                  (sloth.concat' sloth.xdgConfigHome "/gtk-3.0")
                  (sloth.concat' sloth.xdgConfigHome "/gtk-4.0")
                  (sloth.concat' sloth.xdgConfigHome "/qt5ct")
                  (sloth.concat' sloth.xdgConfigHome "/qt6ct")
                  (sloth.concat' sloth.xdgConfigHome "/Kvantum")
                  (sloth.concat' sloth.xdgConfigHome "/kdeglobals")
                  (sloth.concat' sloth.xdgConfigHome "/fontconfig")
                  (sloth.concat' sloth.xdgConfigHome "/dconf")
                ];
              };
            };
          };
      }).config.env;
  };
}
