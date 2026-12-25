# Flake wiring and global defaults.
#
# Every file under modules/ is a flake-parts module (auto-imported by
# import-tree). Features publish plain NixOS / home-manager modules under
# `flake.modules.<class>.<name>`; hosts pick them with `imports`.
{
  inputs,
  lib,
  moduleLocation,
  config,
  ...
}: let
  # Aseprite's Skia m124 uses an F16C builtin that Clang 23 no longer exposes.
  # Build that dependency with the previous LLVM toolchain until Skia is fixed.
  # TODO: Remove when fixed
  skiaAsepriteClangCompat = final: prev: {
    skia-aseprite = prev.skia-aseprite.override {
      clangStdenv = prev.llvmPackages_22.stdenv;
    };
  };
in {
  # Systems for perSystem outputs
  config.systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin"];

  config.perSystem = {system, ...}: {
    _module.args.pkgs = import inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
      overlays = [skiaAsepriteClangCompat];
    };
  };

  # Same as flake-parts' `flakeModules.modules`, but each module gets a `key`
  # so importing it from several places only applies it once.
  options.flake.modules = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.deferredModule);
    default = {};
    description = "NixOS / home-manager modules published by this flake, by class.";
    apply = lib.mapAttrs (class:
      lib.mapAttrs (name: module: {
        key = "${toString moduleLocation}#modules.${class}.${name}";
        _class = class;
        _file = "${toString moduleLocation}#modules.${class}.${name}";
        imports = [module];
      }));
  };

  # Global defaults, imported by every host.
  config.flake.modules.nixos.defaults = {lib, ...}: {
    imports = [inputs.home-manager.nixosModules.home-manager];

    options.my.display.scale = lib.mkOption {
      type = lib.types.either lib.types.int lib.types.float;
      default = 1.0;
      description = "Display scale factor for this host (read from HM via osConfig).";
    };

    config = {
      system.stateVersion = "25.11";
      nixpkgs.config.allowUnfree = true;
      nixpkgs.overlays = [skiaAsepriteClangCompat];
      home-manager.sharedModules = [config.flake.modules.homeManager.defaults];
    };
  };

  config.flake.modules.homeManager.defaults = {
    nixpkgs.config.allowUnfree = true;
    nixpkgs.overlays = [skiaAsepriteClangCompat];
    home.stateVersion = "25.11";
    programs.home-manager.enable = true;
  };
}
