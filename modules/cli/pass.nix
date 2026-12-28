{ self, ... }:
{
  flake.modules.homeManager.cli-pass =
    { config, pkgs, ... }:
    let
      storeDir = "${config.xdg.dataHome}/password-store";
    in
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
            PASSWORD_STORE_DIR = storeDir;
            PASSWORD_STORE_CLIP_TIME = "30";
            PASSWORD_STORE_GENERATED_LENGTH = "32";
            PASSWORD_STORE_ENABLE_EXTENSIONS = "true";
          };
          package = pkgs.pass-wayland.withExtensions (exts: [
            exts.pass-otp
            exts.pass-file
            exts.pass-audit
            exts.pass-update
            # Workaround: pykeepass 4.2.0 test fixture fails under pyotp >= 2.12.5's 80-bit minimum secret check
            (exts.pass-import.override {
              python3Packages = pkgs.python3Packages // {
                pykeepass = pkgs.python3Packages.pykeepass.overridePythonAttrs {
                  doCheck = false;
                };
              };
            })
          ]);
        };
      };

      services.pass-secret-service = {
        enable = true;
        storePath = storeDir;
      };
    };
}
