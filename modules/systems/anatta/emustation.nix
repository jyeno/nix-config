{
  flake.modules.nixos.anatta-emustation =
    {
      lib,
      pkgs,
      ...
    }:
    {
      hardware = {
        graphics.enable = true;
        xpadneo.enable = true;
      };

      security.rtkit.enable = true;

      services = {
        udev.packages = [ pkgs.game-devices-udev-rules ];

        pipewire = {
          enable = true;
          alsa.enable = true;
          alsa.support32Bit = pkgs.stdenv.hostPlatform.isx86_64;
          pulse.enable = true;
          wireplumber.enable = true;
        };

        # Boot straight into Pegasus under a lightweight Wayland kiosk (no Xorg/LightDM overhead)
        greetd = {
          enable = true;
          settings.default_session = {
            command = "${lib.getExe pkgs.cage} -s -- ${lib.getExe pkgs.pegasus-frontend}";
            user = "jyeno";
          };
        };
      };

      # Emulation frontend and RetroArch cores tuned for RPi3 (VideoCore IV / GLES2)
      environment.systemPackages = with pkgs; [
        pegasus-frontend
        (retroarch.withCores (
          cores: with cores; [
            snes9x2010 # Super Nintendo (lighter on RPi3)
            fceumm # NES
            genesis-plus-gx # Mega Drive / Sega Genesis
            mgba # Game Boy Advance
            gambatte # Game Boy / Game Boy Color
            pcsx-rearmed # PlayStation 1 (ARM/GLES2 friendly)
          ]
        ))
      ];
    };
}
