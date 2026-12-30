{
  inputs,
  lib,
  self,
  ...
}:
let
  mkCoreStylix = pkgs: {
    enable = true;
    autoEnable = lib.mkDefault true;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/da-one-sea.yaml";
    fonts = {
      monospace = {
        package = pkgs.maple-mono.NF;
        name = "Maple Mono NF";
      };

      serif = {
        package = pkgs.source-serif;
        name = "Source Serif 4";
      };

      sansSerif = {
        package = pkgs.inter;
        name = "Inter";
      };

      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };
  };
in
{
  flake.modules = {
    nixos.stylix-jyeno =
      { config, pkgs, ... }:
      let
        plasmaEnabled = config.services.desktopManager.plasma6.enable;
      in
      {
        imports = [ self.modules.nixos.stylix ];
        stylix = (mkCoreStylix pkgs) // {
          enableReleaseChecks = false;
          image = ./wallpapers/fatty.jpg;
          imageScalingMode = "stretch";
          targets = {
            gnome.enable = false;
            gnome-text-editor.enable = false;
          };
          cursor = {
            name = "Bibata-Modern-Ice";
            package = pkgs.bibata-cursors;
            size = 32;
          };
        };

        home-manager.sharedModules = [
          (
            { config, ... }:
            {
              stylix.targets = {
                firefox.profileNames = [ config.home.username ];
                gnome.enable = false;
                gnome-text-editor.enable = false;
                # Stylix's HM qt target only supports qtct/kvantum, which breaks Plasma 6 QML/plasmashell
                qt.enable = !plasmaEnabled;
                # River is unused; Stylix's river-classic target references deprecated river settings
                river-classic.enable = false;
              };
            }
          )
        ];
      };

    homeManager.stylix-jyeno =
      { pkgs, ... }:
      {
        imports = [ self.modules.homeManager.stylix ];
        stylix = (mkCoreStylix pkgs) // {
          enableReleaseChecks = false;
          targets = {
            gnome.enable = false;
            gnome-text-editor.enable = false;
            river-classic.enable = false;
          };
        };
      };

    nixOnDroid.stylix-jyeno = {
      imports = [ self.modules.nixOnDroid.stylix ];
      # Pull scheme + Maple Mono NF from unstable nixpkgs (nix-on-droid 24.05 predates maple-mono.NF)
      stylix = (mkCoreStylix inputs.nixpkgs.legacyPackages.aarch64-linux) // {
        # nix-on-droid flakes forbid setting nixpkgs.overlays inside modules
        overlays.enable = false;
        homeManagerIntegration.autoImport = false;
      };
    };
  };
}
