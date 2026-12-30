{
  description = "Odin development environment using the official upstream binary release + Raylib dependencies";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = {
    self,
    nixpkgs,
  }: let
    system = "x86_64-linux";
    pkgs = import nixpkgs {inherit system;};

    raylibDeps = with pkgs; [
      libGL
      libGLU
      libx11
      libxrandr
      libXinerama
      libxcursor
      libxxf86vm
      libXi
    ];

    odin = pkgs.stdenv.mkDerivation {
      pname = "odin";
      version = "dev-2026-12a";

      src = pkgs.fetchurl {
        url = "https://github.com/odin-lang/Odin/releases/download/dev-2026-12a/odin-linux-amd64-dev-2026-12a-christmas.tar.gz";

        # SHA256 published by the official GitHub release.
        hash = "sha256-iR7dKN1DCSWx0i3g1z5zHrmnTQSb8W7lAkTpcLlMAMM=";
      };

      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        makeWrapper
      ];

      buildInputs = with pkgs;
        [
          stdenv.cc.cc.lib
          zlib
        ]
        ++ raylibDeps;

      dontBuild = true;

      installPhase = ''
        runHook preInstall

        mkdir -p "$out/share/odin"
        mkdir -p "$out/bin"

        # Preserve the complete official Odin distribution:
        # odin, base, core, vendor, etc.
        cp -a . "$out/share/odin/"

        # Keep ODIN_ROOT pointing to the original distribution.
        makeWrapper \
          "$out/share/odin/odin" \
          "$out/bin/odin" \
          --set ODIN_ROOT "$out/share/odin" \
          --prefix PATH : "${pkgs.lib.makeBinPath [pkgs.clang]}"

        runHook postInstall
      '';

      meta = {
        description = "Official upstream Odin compiler";
        homepage = "https://odin-lang.org/";
        license = pkgs.lib.licenses.bsd3;
        platforms = ["x86_64-linux"];
        mainProgram = "odin";
      };
    };
  in {
    devShells.${system}.default = pkgs.mkShell {
      packages =
        [
          odin
          pkgs.ols
          pkgs.clang
        ]
        ++ raylibDeps;

      shellHook = ''
        export LIBRARY_PATH="${pkgs.lib.makeLibraryPath raylibDeps}''${LIBRARY_PATH:+:$LIBRARY_PATH}"

        export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath raylibDeps}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

        echo "Odin: official upstream binary"
        odin version
      '';
    };
  };
}
