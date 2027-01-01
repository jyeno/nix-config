{ inputs, self, ... }:
{
  flake-file.inputs.secrets = {
    url = "git+ssh://git@github.com/jyeno/secrets-me?shallow=1";
    flake = false;
  };

  flake.modules = {
    nixos.jyeno-desktop =
      { config, ... }:
      {
        imports = [
          self.modules.nixos.secrets
        ];

        users.users.jyeno.hashedPasswordFile = config.age.secrets.jyeno-pass.path;
        age = {
          secrets."jyeno-pass".file = "${inputs.secrets}/users/jyeno.age";
          secrets."jyeno-key" = {
            file = "${inputs.secrets}/users/jyeno-key.age";
            path = "${config.home-manager.users.jyeno.home.homeDirectory}/.ssh/id_ed25519";
            mode = "0600";
            owner = "jyeno";
          };
        };
      };

    homeManager.jyeno-desktop = {
      imports = [
        self.modules.homeManager.secrets
      ]; # the best would be to add jyeno-key here but cant because the default key requires password
    };
  };
}
