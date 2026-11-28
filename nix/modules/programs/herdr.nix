# Herdr — desktop app, persistent core, and terminal UI.
{inputs, ...}: {
  flake.modules.homeManager.herdr = {pkgs, ...}: let
    system = pkgs.stdenv.hostPlatform.system;
    herdrPackages = inputs.llm-agents.packages.${system};
  in {
    home.packages = [
      herdrPackages.herdr-app
      herdrPackages.herdr-core
    ];

    # The desktop app's settings stay writable for in-app customization.
    # The terminal UI has its own configuration and runtime.
    programs.herdr = {
      enable = true;
      mutableSettings = true;
      settings.onboarding = false;
    };
  };
}
