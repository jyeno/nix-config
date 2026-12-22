{
  flake.modules.nixos.gaming-gamescope = {
    programs.gamescope = {
      enable = true;
      args = [
        "-S"
        "fit"
        "--rt"
        "--immediate-flips"
      ];
    };
  };
}
