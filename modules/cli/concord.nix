{ self, ... }:
{
  flake.modules.homeManager.cli-concord = {
    imports = [
      (self.lib.mkHomePersistence {
        directories = [ (self.lib.privateDir ".local/state/concord") ];
      })
    ];

    programs.concord.enable = true;
  };
}
