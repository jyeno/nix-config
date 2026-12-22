{ lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      mkDpdfnetLadspa =
        {
          lib,
          rustPlatform,
          fetchFromGitHub,
          fetchurl,
          python3,
          openvino,
          # Only the 48 kHz models work in EasyEffects, which always instantiates the
          # plugin at 48 kHz (the 16 kHz ones would just pass audio through).
          model ? "dpdfnet2_48khz_hr",
        }:
        let
          # Pinned Hugging Face revision + sha256s, copied from upstream's PKGBUILD.
          hfRev = "dd6818d00f50c836fed43a6243ebe49116de5964";
          onnxHashes = {
            baseline = "371d26182aff0e1e0d31354e24c81f79cd57458f5a7dd003fc10a7ebf64255e0";
            dpdfnet2 = "4f0ee28935b4a32abecc717d745416976565834d839601acf43031094b4dc94c";
            dpdfnet4 = "42a386d3601922f474c4309927e1f471cce422e9bd8e3fd3967bb943bac36c01";
            dpdfnet8 = "899d4f23f3ff86edbffa8c537e4bcbdc49da1b4e84e0ef390611e0604a3b26cb";
            dpdfnet2_48khz_hr = "7f0575a5cec0ba4ffd8f8bd657e06d007e4ccdd955d76faab922b9d3291dc14b";
            dpdfnet8_48khz_hr = "7b3afbb260a08fe9af3d16e3bda992971be1e7e951d1dee7c2d235f5c43f5631";
          };
          onnxFile = fetchurl {
            url = "https://huggingface.co/Ceva-IP/DPDFNet/resolve/${hfRev}/onnx/${model}.onnx";
            sha256 = onnxHashes.${model};
          };
          python = python3.withPackages (ps: [
            ps.numpy
            ps.onnx
            ps.openvino
          ]);
        in
        rustPlatform.buildRustPackage {
          pname = "dpdfnet-ladspa-${model}";
          version = "0.2.0-unstable-2026-09-09";

          src = fetchFromGitHub {
            owner = "biglinux";
            repo = "dpdfnet-ladspa";
            rev = "99841244971d5d375faef7c678842803019f91b8";
            hash = "sha256-YAYOo6n0nX6nWQPrMN5W0T+Q+ekGKtIsldpv7rvmiWs=";
          };

          cargoHash = "sha256-U1inTRHPnEgzxnmWmGPkPZGVP0YuOhqmS3Tp/sOeADg=";

          nativeBuildInputs = [ python ];

          env = {
            DPDFNET_MODEL = model;
            # Lets openvino-sys' build script find libopenvino_c to link against.
            LD_LIBRARY_PATH = "${lib.getLib openvino}/lib";
          };

          # - EasyEffects looks for HushMic's plugin: libdpdfnet_ladspa.so with label
          #   "dpdfnet_mono". This one has the same ports (one audio in, one audio
          #   out, "Attenuation Limit (dB)"), only a per-model label, so rename it.
          # - Upstream dlopens OpenVINO via a search of FHS paths to survive Arch
          #   soname bumps; link it normally instead so the .so gets a store RPATH.
          postPatch = ''
            substituteInPlace build.rs \
              --replace-fail 'format!("{name}_mono")' '"dpdfnet_mono".to_string()'
            substituteInPlace Cargo.toml \
              --replace-fail 'openvino = { version = "0.10", features = ["runtime-linking"] }' 'openvino = "0.10"'
          '';

          # ONNX -> OpenVINO IR, embedded into the .so by build.rs.
          preBuild = ''
            python scripts/prepare_model.py --model ${model} --src-onnx ${onnxFile}
          '';

          installPhase = ''
            runHook preInstall
            install -Dm755 target/*/release/libdpdfnet_ladspa.so -t $out/lib/ladspa
            runHook postInstall
          '';

          meta = {
            description = "DPDFNet speech enhancement LADSPA plugin (${model}), OpenVINO runtime";
            homepage = "https://github.com/biglinux/dpdfnet-ladspa";
            license = with lib.licenses; [
              mit
              asl20
            ];
            platforms = [ "x86_64-linux" ];
          };
        };
    in
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isx86_64 {
        dpdfnet-ladspa = pkgs.callPackage mkDpdfnetLadspa { };
      };
    };
}
