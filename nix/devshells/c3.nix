{
  description = "C3 development environment with raylib's dependencies";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      c3ls = pkgs.stdenv.mkDerivation {
        pname = "c3ls";
        version = "1.4.18"; # drop the "v" prefix by convention
        src = pkgs.fetchFromGitHub {
          owner = "c3lang";
          repo = "c3ls";
          # Main goes with c3 main
          rev = "v1.4.18";
          hash = "sha256-hw7sfbVm/svJ/yVuON5Nb8m4dwp923JmfYiVcSxQ+5k=";
        };

        nativeBuildInputs = [pkgs.c3c];

        buildPhase = ''
          runHook preBuild
          export HOME="$TMPDIR"          # c3c wants a writable cache dir
          c3c build -O2
          runHook postBuild
        '';

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/bin"
          cp build/c3ls "$out/bin/"
          runHook postInstall
        '';

        meta.mainProgram = "c3ls";
      };
      tools = [pkgs.c3c c3ls];
      raylibDeps = with pkgs; [
        libGL
        libx11
        libxrandr
        libXinerama
        libxcursor
        libxxf86vm
        libXi
      ];
    in {
      devShells.default = pkgs.mkShell {
        packages = tools ++ raylibDeps;

        shellHook = ''
          export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath raylibDeps}:$LD_LIBRARY_PATH"
          echo "C3 with x11 libs loaded for raylib"
        '';
      };
    });
}
