{ self, ... }:
{
  flake.modules.homeManager.cli-gpg = {
    imports = [
      (self.lib.mkHomePersistence {
        directories = [ (self.lib.privateDir ".gnupg") ];
      })
    ];

    programs.gpg.enable = true;
  };
}
