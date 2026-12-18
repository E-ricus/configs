{
  description = "Development shell for Mojo ";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {nixpkgs, ...}: let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfreePredicate = pkg: (pkg.pname or "") == "mojo-bin";
    };
  in {
    devShells.${system}.default = pkgs.mkShell {
      packages = [pkgs.pixi pkgs.libbsd];

      shellHook = ''
        driverLib=/run/opengl-driver/lib
        if [ -f "$driverLib/libcuda.so.1" ]; then
          export LD_LIBRARY_PATH="$driverLib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        fi
        unset driverLib
        export LD_LIBRARY_PATH="${pkgs.libbsd}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
      '';
    };
  };
}
