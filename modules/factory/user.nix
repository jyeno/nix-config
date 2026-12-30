{ self, ... }:
{
  flake.lib.factory.user = username: isAdmin: {
    nixos."${username}" =
      {
        lib,
        pkgs,
        config,
        ...
      }:
      let
        ifTheyExist = groups: builtins.filter (group: builtins.hasAttr group config.users.groups) groups;
      in
      {
        users.users."${username}" = {
          isNormalUser = true;
          home = "/home/${username}";
          shell = pkgs.fish;
          extraGroups =
            lib.optionals isAdmin [
              "wheel"
            ]
            ++ [
              "video"
              "audio"
              "input"
            ]
            ++ ifTheyExist [
              "uinput"
              "network"
              "seat"
              "wireshark"
              "i2c"
              "mysql"
              "docker"
              "podman"
              "git"
              "libvirtd"
              "deluge"
              "gamemode"
            ];
        };

        home-manager.users."${username}".imports = [
          self.modules.homeManager."${username}"
        ];
      };

    homeManager."${username}" =
      { lib, pkgs, ... }:
      {
        home = {
          username = lib.mkDefault username;
          packages = with pkgs; [
            unzip
            ripgrep
            jq
            eza
            dnsutils
            socat
            nmap
            file
            which
            gnutar
          ];
        };
        programs.home-manager.enable = true;
        systemd.user.startServices = lib.mkDefault "sd-switch";
      };
  };
}
