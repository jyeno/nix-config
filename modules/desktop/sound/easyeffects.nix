{ self, ... }:
{
  flake.modules.homeManager.desktop-easyeffects =
    { lib, pkgs, ... }:
    let
      micPreset = ./mic_sound_filter.json;
      isX86_64 = pkgs.stdenv.hostPlatform.isx86_64;
      dpdfnet = self.packages.${pkgs.stdenv.hostPlatform.system}.dpdfnet-ladspa;
      easyeffectsPkg =
        if isX86_64 then
          pkgs.easyeffects.overrideAttrs (old: {
            preFixup = (old.preFixup or "") + ''
              qtWrapperArgs+=(
                --prefix LADSPA_PATH : "${dpdfnet}/lib/ladspa"
              )
            '';
          })
        else
          pkgs.easyeffects;
    in
    {
      home.packages = [
        pkgs.deepfilternet
      ]
      ++ lib.optional isX86_64 dpdfnet;
      services.easyeffects = {
        enable = true;
        package = easyeffectsPkg;
        preset = {
          input = "micSoundFilter";
        };
        extraPresets.micSoundFilter = builtins.fromJSON (builtins.readFile micPreset);
      };
      systemd.user.services.easyeffects.Unit.X-Restart-Triggers = [
        (builtins.hashString "sha256" (builtins.readFile micPreset))
      ];
    };
}
