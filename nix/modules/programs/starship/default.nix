{...}: {
  flake.modules.homeManager.starship = {pkgs, ...}: {
    home.packages = [
      pkgs.starship
    ];
    xdg.configFile."starship.toml".text = builtins.readFile ./starship.toml;
  };
}
