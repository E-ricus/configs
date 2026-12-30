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

      # c3ls ships prebuilt binaries as release assets, one archive per
      # platform/arch. Fetch the matching one instead of building from source.
      c3ls = let
        version = "1.4.20";
        inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin isAarch64 isx86_64;
        platform =
          if isLinux
          then "linux"
          else if isDarwin
          then "macos"
          else throw "c3ls: unsupported platform";
        arch =
          if isAarch64
          then "aarch64"
          else if isx86_64
          then "x86_64"
          else throw "c3ls: unsupported architecture";
        hash = {
          linux = {
            aarch64 = "sha256-x003nx/FLMNX+VdtBcK46QfR4Lt1Z0zqGvn5CA2BWug=";
            x86_64 = "sha256-R62exlyt9GHNGs1AWjlYrVsPj7Jq8skzhJx2sXLV/bc=";
          };
          macos = {
            aarch64 = "sha256-F5AD0wY6r+rMjrzFrjICi2vJZ0MSvv/LuZ4yFg0eS04=";
            x86_64 = "sha256-V8ASVCm+yzs5CRB8s1SzoCuSMdqC6H90Y8F8CEMTCBk=";
          };
        };
      in
        pkgs.stdenv.mkDerivation {
          pname = "c3ls";
          inherit version;
          src = pkgs.fetchurl {
            url = "https://github.com/c3lang/c3ls/releases/download/v${version}/c3ls-${platform}-${arch}.tar.gz";
            hash = hash.${platform}.${arch};
          };

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;

          installPhase = ''
            runHook preInstall
            install -Dm755 c3ls "$out/bin/c3ls"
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
