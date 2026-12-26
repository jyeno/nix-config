{ self, ... }:
{
  flake.modules.homeManager.cli-ssh =
    {
      lib,
      config,
      ...
    }:
    let
      inherit (config.home) username;
      ed25519PubkeyPath = ../../extras/pubkeys/id_${username}.pub;
      ed25519Pubkey =
        if builtins.pathExists ed25519PubkeyPath then builtins.readFile ed25519PubkeyPath else "";
      rsaPubkey = "";
    in
    {
      imports = [
        (self.lib.mkHomePersistence {
          files = [ ".ssh/known_hosts" ];
        })
      ];

      home.file.".ssh/id_ed25519.pub" = lib.mkIf (ed25519Pubkey != "") {
        text = ed25519Pubkey;
      };
      home.file.".ssh/id_rsa.pub" = lib.mkIf (rsaPubkey != "") {
        text = rsaPubkey;
      };

      services.ssh-agent.enable = true;

      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings = {
          "*" = {
            AddKeysToAgent = "4h";
            ForwardAgent = false;
            Compression = false;
            ServerAliveInterval = 0;
            ServerAliveCountMax = 3;
            HashKnownHosts = false;
            UserKnownHostsFile = "~/.ssh/known_hosts";
            ControlMaster = "no";
            ControlPath = "~/.ssh/master-%r@%n:%p";
            ControlPersist = "no";
          };
          openwrt = {
            HostName = "192.168.1.1";
            User = "root";
          };
          alph = {
            HostName = "192.168.1.248";
            User = "root";
          };
          nirvana = {
            HostName = "nirvana.jyeno.cc";
            User = username;
          };
        };
      };
    };
}
