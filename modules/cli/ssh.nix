{ self, ... }:
{
  flake.modules.homeManager.cli-ssh =
    { lib, ... }:
    {
      imports = [
        (self.lib.mkHomePersistence {
          files = [ ".ssh/known_hosts" ];
        })
      ];

      services.ssh-agent.enable = lib.mkDefault true;

      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings."*" = {
          AddKeysToAgent = "4h";
          ForwardAgent = false;
          Compression = false;
          ServerAliveInterval = 60;
          ServerAliveCountMax = 3;
          HashKnownHosts = false;
          UserKnownHostsFile = "~/.ssh/known_hosts";
          ControlMaster = "auto";
          ControlPath = "~/.ssh/cm-%C";
          ControlPersist = "10m";
        };
      };
    };
}
