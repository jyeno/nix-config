{ self, ... }:
{
  flake.modules.nixos.stylix-jyeno =
    { config, pkgs, ... }:
    let
      plasmaEnabled = config.services.desktopManager.plasma6.enable;
    in
    {
      imports = [ self.modules.nixos.stylix ];
      stylix = {
        enable = true;
        autoEnable = true;
        enableReleaseChecks = false;
        image = ./wallpapers/fatty.jpg;
        imageScalingMode = "stretch";
        base16Scheme = "${pkgs.base16-schemes}/share/themes/da-one-sea.yaml";
        cursor = {
          name = "Bibata-Modern-Ice";
          package = pkgs.bibata-cursors;
          size = 32;
        };
        fonts = {
          monospace = {
            package = pkgs.iosevka;
            name = "Iosevka Term";
          };

          serif = {
            package = pkgs.iosevka;
            name = "Iosevka Slab";
          };

          sansSerif = {
            package = pkgs.iosevka;
            name = "Iosevka";
          };

          emoji = {
            package = pkgs.noto-fonts-color-emoji;
            name = "Noto Color Emoji";
          };
        };
      };

      home-manager.sharedModules = [
        (
          { config, lib, ... }:
          {
            stylix.targets = {
              firefox.profileNames = [ config.home.username ];
              # Stylix's HM qt target only supports qtct/kvantum, which breaks Plasma 6 QML/plasmashell
              qt.enable = !plasmaEnabled;
              # River is unused; Stylix still references deprecated wayland.windowManager.river.settings
              river.enable = false;
              # Workaround until Stylix updates vim.statusline.lualine.theme -> setupOpts.options.theme
              nvf.enable = false;
            };

            programs.nvf.settings.vim = lib.mkIf config.programs.nvf.enable {
              theme = {
                enable = true;
                name = "base16";
                base16-colors = {
                  inherit (config.lib.stylix.colors.withHashtag)
                    base00
                    base01
                    base02
                    base03
                    base04
                    base05
                    base06
                    base07
                    base08
                    base09
                    base0A
                    base0B
                    base0C
                    base0D
                    base0E
                    base0F
                    ;
                };
              };
              statusline.lualine.setupOpts.options.theme = "base16";
            };
          }
        )
      ];
    };
}
