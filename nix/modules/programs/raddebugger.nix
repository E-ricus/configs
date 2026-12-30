# RAD Debugger — a native, user-mode, multi-process, graphical debugger.
# Linux x64 only; built from source because Epic ships no Linux binaries.
{inputs, ...}: {
  flake.modules.homeManager.raddebugger = {pkgs, lib, ...}: let
    rev = inputs._meta.raddebugger.rev;
    version = builtins.substring 0 7 rev;

    desktopItem = pkgs.writeText "raddbg.desktop" ''
      [Desktop Entry]
      Type=Application
      Name=RAD Debugger
      Comment=A native, user-mode, multi-process, graphical debugger
      Exec=raddbg
      Icon=raddbg
      Terminal=false
      Categories=Development;Debugger;
    '';

    raddebugger = pkgs.stdenv.mkDerivation (finalAttrs: {
      pname = "raddebugger";
      inherit version;

      src = inputs.raddebugger;

      # GCC (stdenv's default compiler) plus pkg-config to resolve the
      # graphics/font libraries (freetype2, x11, gl, egl).
      nativeBuildInputs = with pkgs; [ pkg-config ];

      buildInputs = with pkgs; [
        freetype
        libx11
        libxext
        libxfixes
        libxrandr
        libglvnd # libGL/libEGL + gl.pc/egl.pc
      ];

      # Embed the pinned commit so `raddbg --version` reports a useful build.
      RADDBG_GIT_HASH = version;
      RADDBG_GIT_HASH_FULL = rev;

      # build.sh has a `#!/bin/bash` shebang; point it at the store's bash,
      # then use GCC (build.sh's `gcc` mode) to match stdenv's exported CC/AR.
      postPatch = ''
        patchShebangs build.sh
      '';

      buildPhase = ''
        runHook preBuild
        ./build.sh gcc raddbg radbin release
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        install -Dm755 build/raddbg $out/bin/raddbg
        install -Dm755 build/radbin $out/bin/radbin
        install -Dm644 data/logo.png $out/share/icons/hicolor/256x256/apps/raddbg.png
        install -Dm644 ${desktopItem} $out/share/applications/raddbg.desktop
        runHook postInstall
      '';

      meta = with lib; {
        description = "A native, user-mode, multi-process, graphical debugger";
        homepage = "https://github.com/EpicGames/raddebugger";
        license = licenses.mit;
        platforms = [ "x86_64-linux" ];
        mainProgram = "raddbg";
      };
    });
  in {
    home.packages = [ raddebugger ];
  };
}
