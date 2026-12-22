{ self, ... }:
{
  flake.modules.homeManager.cli-ai =
    { pkgs, ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          directories = [
            (self.lib.privateDir ".gemini")
            (self.lib.privateDir ".config/antigravity")
          ];
        })
      ];

      home.packages = [
        pkgs.antigravity-cli
      ];
    };
}
