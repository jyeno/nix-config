{ lib, self, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      version = "0.25.4";
      mkMhguRecomp =
        {
          lib,
          stdenv,
          fetchurl,
          autoPatchelfHook,
          vulkan-loader,
          zlib,
          libusb1,
          libglvnd,
          wayland,
          libxkbcommon,
          libdecor,
          libx11,
          libxext,
          libxcursor,
          libxi,
          libxfixes,
          libxrandr,
          libxscrnsaver,
          libxtst,
          libdrm,
          fribidi,
          libthai,
          pipewire,
          libpulseaudio,
          alsa-lib,
          dbus,
          udev,
          liburing,
        }:
        let
          sdlRuntimeLibs = [
            vulkan-loader
            libusb1
            libglvnd
            wayland
            libxkbcommon
            libdecor
            libx11
            libxext
            libxcursor
            libxi
            libxfixes
            libxrandr
            libxscrnsaver
            libxtst
            libdrm
            fribidi
            libthai
            pipewire
            libpulseaudio
            alsa-lib
            dbus
            udev
            liburing
          ];
        in
        stdenv.mkDerivation {
          pname = "mhgu-recomp";
          inherit version;

          src = fetchurl {
            url = "https://github.com/morerokk/MHGURecomp/releases/download/${version}/Linux-MHGURecomp.${version}.tar.gz";
            hash = "sha256-yXniIwyQCV5O8dj41fb0KzT7QFyWAubtR0xrxcHgPUs=";
          };

          nativeBuildInputs = [
            autoPatchelfHook
          ];

          buildInputs = [
            stdenv.cc.cc.lib
            zlib
          ]
          ++ sdlRuntimeLibs;

          # Ensure SDL3's dlopen targets stay in RUNPATH even though they aren't DT_NEEDED
          runtimeDependencies = sdlRuntimeLibs;

          # Optional SDL3 / Steam runtime backends not needed on NixOS + PipeWire
          autoPatchelfIgnoreMissingDeps = [
            "libGLES_CM.so.1"
            "libjack.so.0"
            "libsndio.so.7"
            "libsteam_api.so"
          ];

          dontConfigure = true;
          dontBuild = true;
          # Keep debug symbols intact and avoid stripping the precompiled runtime
          dontStrip = true;

          installPhase = ''
            runHook preInstall

            install -Dm755 mhgurecomp -t "$out/libexec/mhgu-recomp"
            install -Dm755 mhgugame.so -t "$out/libexec/mhgu-recomp"
            install -Dm644 pipelines.list mhgurecomp-cjk.otf -t "$out/libexec/mhgu-recomp"
            install -Dm644 bonus/system -t "$out/libexec/mhgu-recomp/bonus"
            install -Dm644 licenses/* -t "$out/share/licenses/mhgu-recomp"

            mkdir -p "$out/bin"
            cat > "$out/bin/mhgurecomp" <<'EOF'
            #!/usr/bin/env bash
            set -euo pipefail

            libexec="@out@/libexec/mhgu-recomp"
            export MHGU_HOME="''${MHGU_HOME:-''${XDG_STATE_HOME:-$HOME/.local/state}/MHGURecomp}"
            games_dir="''${MHGU_GAMES_DIR:-$HOME/games/MHGURecomp}"
            export MHGU_DATA_DIR="''${MHGU_DATA_DIR:-$games_dir/data}"

            mkdir -p "$MHGU_HOME" "$MHGU_HOME/bonus" "$games_dir/data" "$games_dir/mods" "$games_dir/cheats" "$games_dir/engine_modules"

            # Keep shared data/mods/cheats/engine_modules in the Syncthing games folder while
            # keeping per-host config, shader cache, logs, and Nix store symlinks in MHGU_HOME
            # (saves live separately in ~/.local/share/MHGURecomp/save, synced via Syncthing)
            for sub in mods cheats engine_modules; do
              if [ -L "$MHGU_HOME/$sub" ] || [ ! -e "$MHGU_HOME/$sub" ]; then
                ln -sfn "$games_dir/$sub" "$MHGU_HOME/$sub"
              fi
            done

            ln -sfn "$libexec/pipelines.list" "$MHGU_HOME/pipelines.list"
            ln -sfn "$libexec/mhgurecomp-cjk.otf" "$MHGU_HOME/mhgurecomp-cjk.otf"
            ln -sfn "$libexec/bonus/system" "$MHGU_HOME/bonus/system"

            exec "$libexec/mhgurecomp" "$@"
            EOF

            substituteInPlace "$out/bin/mhgurecomp" \
              --replace-fail "@out@" "$out"
            chmod +x "$out/bin/mhgurecomp"

            runHook postInstall
          '';

          meta = {
            description = "Static recompilation PC port of Monster Hunter Generations Ultimate";
            homepage = "https://github.com/morerokk/MHGURecomp";
            license = lib.licenses.mit;
            mainProgram = "mhgurecomp";
            platforms = [ "x86_64-linux" ];
          };
        };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
        mhgu-recomp = pkgs.callPackage mkMhguRecomp { };
      };
    };

  flake.modules.homeManager.gaming-mhgu-recomp =
    {
      lib,
      pkgs,
      osConfig ? { },
      ...
    }:
    let
      isX86_64 = pkgs.stdenv.hostPlatform.isx86_64;
      syncthingEnabled = osConfig.services.syncthing.enable or false;
      rawPkg = self.packages.${pkgs.stdenv.hostPlatform.system}.mhgu-recomp;
      pkg = self.lib.mkSandboxedGui pkgs (
        { sloth, ... }:
        {
          app.package = rawPkg;
          flatpak.appId = "io.github.morerokk.MHGURecomp";
          bubblewrap.bind = {
            rw = [
              (sloth.mkdir (sloth.concat' sloth.xdgStateHome "/MHGURecomp"))
              (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/MHGURecomp"))
              (sloth.mkdir (sloth.concat' sloth.homeDir "/games/MHGURecomp"))
            ];
            ro = [
              "/run/udev"
              "/sys/class/input"
              "/sys/class/hidraw"
            ];
            dev = [
              "/dev/input"
            ];
          };
        }
      );
    in
    {
      imports = [
        (self.lib.mkHomePersistence {
          # When services-syncthing is enabled, it persists & syncs .local/share/MHGURecomp/save and games/
          directories = [
            ".local/state/MHGURecomp"
          ]
          ++ lib.optional (!syncthingEnabled) ".local/share/MHGURecomp/save";
        })
      ];

      home.packages = lib.optional isX86_64 pkg;

      xdg.desktopEntries.mhgu-recomp = lib.mkIf isX86_64 {
        name = "MHGU Recomp";
        genericName = "Monster Hunter Generations Ultimate";
        comment = "Native PC port of Monster Hunter Generations Ultimate";
        exec = lib.getExe pkg;
        terminal = false;
        categories = [ "Game" ];
      };
    };
}
