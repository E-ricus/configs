{...}: {
  flake.modules.homeManager.browsers = {
    pkgs,
    config,
    ...
  }: {
    # Ladybird not compiling
    # home.packages = [pkgs.ladybird pkgs.brave];
    home.packages = [pkgs.brave];
    programs.firefox = {
      enable = true;
      configPath = "${config.xdg.configHome}/mozilla/firefox";
    };
  };
}
