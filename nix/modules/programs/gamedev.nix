{...}: {
  flake.modules.homeManager.gamedev = {
    osConfig,
    pkgs,
    lib,
    ...
  }: let
    # TODO: Remove when fixed upstream
    skiaAseprite = pkgs.skia-aseprite.overrideAttrs (old: {
      # Clang 22+ does not provide Skia m124's unmasked F16C builtin.
      # Use skcms's existing vectorized software conversion fallback under Clang.
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace modules/skcms/src/Transform_inl.h \
            --replace-fail \
              '#if !defined(USING_AVX_F16C) && defined(USING_AVX) && defined(__F16C__)' \
              '#if !defined(USING_AVX_F16C) && defined(USING_AVX) && defined(__F16C__) && !defined(__clang__)'

          substituteInPlace modules/skcms/src/skcms_TransformHsw.cc \
            --replace-fail '#define USING_AVX_F16C' ""
        '';
    });

    aseprite = pkgs.aseprite.override {
      skia-aseprite = skiaAseprite;
    };

    # Aseprite uses integer screen/UI scale (1, 2, 3…).
    # Ceil the host display scale so e.g. 1.75 -> 2.
    # TODO: fix cursor that is gigantic
    aseScale = let
      floored = builtins.floor osConfig.my.display.scale;
    in
      if floored < osConfig.my.display.scale
      then floored + 1
      else floored;
  in {
    home.packages = [aseprite pkgs.godot_4_8 pkgs.blender];

    # Seed aseprite preferences on first install so the UI
    # is correctly scaled without manual configuration.
    home.activation.aseprite-config = lib.hm.dag.entryAfter ["writeBoundary"] ''
                  configFile="$HOME/.config/aseprite/aseprite.ini"
                  if [ ! -f "$configFile" ]; then
                    mkdir -p "$(dirname "$configFile")"
                    cat > "$configFile" << 'EOF'
      [general]
      screen_scale = ${toString aseScale}
      ui_scale = ${toString aseScale}
      EOF
                  fi
    '';
  };
}
