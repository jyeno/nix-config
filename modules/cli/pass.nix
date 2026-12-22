{ self, ... }:
{
  flake.modules.homeManager.cli-pass =
    { config, pkgs, ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [ (self.lib.privateDir ".local/share/password-store") ];
        })
      ];

      programs = {
        browserpass = {
          enable = true;
          browsers = [
            "firefox"
            "chromium"
          ];
        };
        password-store = {
          enable = true;
          settings = {
            PASSWORD_STORE_DIR = "${config.xdg.dataHome}/password-store";
          };
          package = pkgs.pass.withExtensions (exts: [
            exts.pass-otp
            exts.pass-file
            exts.pass-audit
            exts.pass-update
            exts.pass-import
          ]);
        };
      };
      services.pass-secret-service.enable = true;
    };
}
