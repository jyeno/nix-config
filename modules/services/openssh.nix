{
  flake.modules.nixos.services-openssh =
    {
      config,
      ...
    }:
    {
      services.openssh = {
        enable = true;
        hostKeys = [
          {
            path = "${
              if config.environment ? persistence then config.systemConstants.persistDir else ""
            }/etc/ssh/ssh_host_ed25519_key";
            type = "ed25519";
          }
        ];
        settings = {
          PermitRootLogin = "no";
          PasswordAuthentication = false;
        };
      };
    };
}
