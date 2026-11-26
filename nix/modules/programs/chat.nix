{...}: {
  flake.modules.homeManager.chat = {pkgs, ...}: {
    home.packages = [pkgs.stoat-desktop];
  };
}
