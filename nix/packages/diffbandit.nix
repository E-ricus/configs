# DiffBandit terminal diff / VCS workbench and its native FFI library.
#
# Uses the upstream prebuilt release archives because the repository does not
# ship a Cargo.lock, which makes a reproducible source build impractical.
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  glibc,
}: let
  version = "0.3.0";
  targets = {
    x86_64-linux = "x86_64-unknown-linux-gnu";
    aarch64-linux = "aarch64-unknown-linux-gnu";
    x86_64-darwin = "x86_64-apple-darwin";
    aarch64-darwin = "aarch64-apple-darwin";
  };
  hashes = {
    x86_64-linux = "sha256-RV79XeeSurBOiI3KdovlmULmNeQY1TrfA8YsNV11tzg=";
    aarch64-linux = "sha256-w6eZ6qz+gt0KsvWKqoLPPUdyjlhu9ULTOJ1gOZssh+A=";
    x86_64-darwin = "sha256-Zarqwt+ZgFmO6YjyjUC1c2JPOYYFLr3tqUBdEfVDyco=";
    aarch64-darwin = "sha256-mk23bbikOq3GhMRx5F/g96ShjqhPwxoRVLOWBvL0Wuk=";
  };
  system = stdenvNoCC.hostPlatform.system;
  target =
    targets.${system}
      or (throw "diffbandit: unsupported system ${system}");
  ffiLibName =
    if stdenvNoCC.hostPlatform.isDarwin
    then "libdiffbandit_ffi.dylib"
    else "libdiffbandit_ffi.so";
in
  stdenvNoCC.mkDerivation {
    pname = "diffbandit";
    inherit version;

    src = fetchurl {
      url = "https://github.com/CoreyKaylor/diffbandit/releases/download/v${version}/diffbandit-v${version}-${target}.tar.gz";
      hash = hashes.${system};
    };

    sourceRoot = "diffbandit-v${version}-${target}";

    nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [autoPatchelfHook];
    buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [
      glibc
      stdenv.cc.cc.lib
    ];

    dontBuild = true;
    dontConfigure = true;

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin $out/lib $out/include
      install -m755 diffbandit $out/bin/diffbandit
      ln -s diffbandit $out/bin/git-diffbandit
      install -m755 ${ffiLibName} $out/lib/${ffiLibName}
      install -m644 include/diffbandit.h $out/include/diffbandit.h

      runHook postInstall
    '';

    passthru.ffiLibName = ffiLibName;

    meta = {
      description = "Terminal diff, 3-way merge, and Git/Jujutsu workbench with a native FFI library";
      longDescription = ''
        DiffBandit is a terminal diff viewer and Git/Jujutsu/Mercurial workbench
        built around a connector-gutter comparison model. This package also
        provides libdiffbandit_ffi, the optional native Rust core used by
        diffbandit.nvim.
      '';
      homepage = "https://github.com/CoreyKaylor/diffbandit";
      license = lib.licenses.asl20;
      sourceProvenance = with lib.sourceTypes; [binaryNativeCode];
      platforms = builtins.attrNames targets;
      mainProgram = "diffbandit";
    };
  }
