{ self, ... }:
{
  flake.modules.homeManager.jyeno-ssh = {
    imports = [
      self.modules.homeManager.cli-ssh
    ];

    home.file.".ssh/id_ed25519.pub".text = builtins.readFile ../../../extras/pubkeys/id_jyeno.pub;

    programs.ssh.settings = {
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
        User = "jyeno";
      };
    };
  };
}
