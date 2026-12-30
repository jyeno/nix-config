{ self, ... }:
{
  flake.modules.homeManager.desktop-easyeffects =
    { lib, pkgs, ... }:
    let
      micPreset = {
        input = {
          blocklist = [ ];
          "deepfilternet#0" = {
            attenuation-limit = 70.0;
            bypass = false;
            input-gain = 0.0;
            max-df-processing-threshold = 20.0;
            max-erb-processing-threshold = 30.0;
            min-processing-buffer = 0;
            min-processing-threshold = -10.0;
            model = "DPDFNet";
            mono-processing = true;
            output-gain = 0.0;
            post-filter-beta = 0.019999999552965164;
          };
          "filter#0" = {
            balance = 0.0;
            bypass = false;
            decramp = "Off";
            equal-mode = "IIR";
            frequency = 80.0;
            gain = 0.0;
            input-gain = 0.0;
            mode = "BWC (BT)";
            output-gain = 0.0;
            quality = 0.7;
            slope = "x2";
            type = "High-pass";
            width = 4.0;
          };
          "gate#0" = {
            attack = 4.0;
            bypass = false;
            curve-threshold = -45.0;
            curve-zone = -2.0;
            dry = -80.0;
            dry-wet-balance = 100.0;
            hold = 0.0;
            hpf-frequency = 120.0;
            hpf-mode = "12 dB/oct";
            hysteresis = true;
            hysteresis-threshold = -3.0;
            hysteresis-zone = -1.0;
            input-gain = 0.0;
            input-to-link = 0.0;
            input-to-sidechain = 0.0;
            link-to-input = 0.0;
            link-to-sidechain = 0.0;
            lpf-frequency = 20000.0;
            lpf-mode = "Off";
            makeup = 1.0;
            output-gain = 0.0;
            reduction = -15.0;
            release = 160.0;
            sidechain = {
              lookahead = 0.0;
              mode = "RMS";
              preamp = 0.0;
              reactivity = 10.0;
              source = "Middle";
              stereo-split-source = "Left/Right";
              type = "Internal";
            };
            sidechain-to-input = 0.0;
            sidechain-to-link = 0.0;
            stereo-split = false;
            wet = -1.0;
          };
          plugins_order = [
            "deepfilternet#0"
            "filter#0"
            "gate#0"
          ];
        };
      };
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
        extraPresets.micSoundFilter = micPreset;
      };
      systemd.user.services.easyeffects.Unit.X-Restart-Triggers = [
        (builtins.hashString "sha256" (builtins.toJSON micPreset))
      ];
    };
}
