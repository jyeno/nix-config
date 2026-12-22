{
  flake.modules.nixos.anatta-emustation =
    {
      lib,
      pkgs,
      ...
    }:
    {
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = pkgs.stdenv.hostPlatform.isx86_64;
        pulse.enable = true;
      };

      # 3. Pacotes de Emulação e Jogos
      environment.systemPackages = with pkgs; [
        # Pegasus Frontend (controller-friendly replacement for EmulationStation)
        pegasus-frontend

        # RetroArch customizado com os Cores instalados declarativamente
        (retroarch.withCores (
          cores: with cores; [
            snes9x # Super Nintendo
            fceumm # NES / Nintendinho
            genesis-plus-gx # Mega Drive / Sega Genesis
            mgba # Game Boy Advance
            gambatte # Game Boy / Game Boy Color
            beetle-psx-hw # PlayStation 1
          ]
        ))
      ];

      # 4. Inicialização automática direto no Pegasus Frontend
      services.xserver = {
        enable = true;
        desktopManager.xterm.enable = false;
        windowManager.session = [
          {
            name = "pegasus";
            start = ''
              exec ${lib.getExe pkgs.pegasus-frontend}
            '';
          }
        ];
      };

      services.displayManager = {
        defaultSession = "none+pegasus";
        autoLogin = {
          enable = true;
          user = "jyeno";
        };
      };
    };
}
