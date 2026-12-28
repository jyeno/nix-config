{ self, ... }:
{
  flake.modules.homeManager.cli-gpg =
    { lib, pkgs, ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [ (self.lib.privateDir ".gnupg") ];
        })
      ];

      programs.gpg = {
        enable = true;
        settings = {
          personal-cipher-preferences = "AES256 AES192 AES";
          personal-digest-preferences = "SHA512 SHA384 SHA256";
          default-preference-list = "SHA512 SHA384 SHA256 AES256 AES192 AES ZLIB BZIP2 ZIP Uncompressed";
          cert-digest-algo = "SHA512";
          keyid-format = "0xlong";
          with-fingerprint = true;
          no-comments = true;
          no-emit-version = true;
          use-agent = true;
        };
      };

      services.gpg-agent = {
        enable = true;
        enableFishIntegration = true;
        # Cache passphrases for a full session (8h idle / 24h max) so pass/git/browserpass
        # only prompt once per day instead of every 10 minutes
        defaultCacheTtl = 28800;
        maxCacheTtl = 86400;
        # Wayland-native GUI prompt (falls back to curses over SSH); overridden to curses on Android
        pinentry.package = lib.mkDefault pkgs.pinentry-qt;
      };
    };
}
