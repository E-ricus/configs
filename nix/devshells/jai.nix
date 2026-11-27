{
  description = "Dev shell with the prebuilt Jacket (Jai) toolchain on PATH";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    # Nix system -> folder holding the extracted release archive.
    # Only systems whose folder exists in this directory are exposed.
    # Download release from: https://github.com/matteopolak/jacket/releases
    releaseDirs = {
      aarch64-linux = ./jacket-linux-arm64;
      x86_64-linux = ./jacket-linux-x64;
    };

    systems =
      builtins.filter (s: builtins.pathExists releaseDirs.${s})
      (builtins.attrNames releaseDirs);

    forAllSystems = f:
      nixpkgs.lib.genAttrs systems
      (system: f nixpkgs.legacyPackages.${system} releaseDirs.${system});

    simpDeps = pkgs:
      with pkgs; [
        libGL
        libx11
        libxrandr
        libXinerama
        libxcursor
        libxxf86vm
        libXi
      ];
  in {
    packages = forAllSystems (pkgs: src: rec {
      jacket = let
        # Work around the pinned auto-patchelf's missing-dependency check
        # treating the dependency name (a string) as an object.
        fixedAutoPatchelf = pkgs.auto-patchelf.overrideAttrs (old: {
          postPatch =
            (old.postPatch or "")
            + ''
              substituteInPlace auto-patchelf.py \
                --replace-fail 'fnmatch(dep.name.name, pattern)' 'fnmatch(dep.name, pattern)'
            '';
        });
      in
        pkgs.stdenv.mkDerivation {
          pname = "jacket";
          version = "prebuilt";
          inherit src;

          nativeBuildInputs = [
            (pkgs.autoPatchelfHook.override {auto-patchelf = fixedAutoPatchelf;})
          ];
          buildInputs =
            [
              pkgs.stdenv.cc.cc.lib # libstdc++, libgcc_s
              pkgs.zlib
              pkgs.zstd
            ]
            ++ simpDeps pkgs;

          # Prebuilt third-party libs under native-libs/ are linked into user
          # programs, not loaded by the tools; don't fail on their deps.
          autoPatchelfIgnoreMissingDeps = true;

          dontConfigure = true;
          dontBuild = true;
          dontStrip = true;

          # The tools find stdlib/ and libjaic_backend.so next to the real
          # executable (symlinks are resolved), so keep the tree intact and
          # symlink the binaries into bin/.
          installPhase = ''
            runHook preInstall
            mkdir -p $out/libexec/jacket $out/bin
            cp -r . $out/libexec/jacket
            for tool in jacket jaic jailint jailsp jaifmt; do
              ln -s $out/libexec/jacket/$tool $out/bin/$tool
            done
            runHook postInstall
          '';
        };
      default = jacket;
    });

    devShells = forAllSystems (pkgs: _: {
      default = pkgs.mkShell {
        packages = [self.packages.${pkgs.stdenv.hostPlatform.system}.jacket] ++ simpDeps pkgs;
        shellHook = ''
          export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath (simpDeps pkgs)}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        '';
      };
    });
  };
}
