# Shared Wayland desktop configuration.
# Combined NixOS (greeter, polkit, portals) + home-manager packages.
{config, ...}: {
  flake.modules.nixos.wayland = {...}: {
    home-manager.sharedModules = [config.flake.modules.homeManager.wayland];
    security.polkit.enable = true;
    services.gnome.gnome-keyring.enable = true;
    programs.dconf.enable = true;
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;

    programs.gpu-screen-recorder.enable = true;
  };

  flake.modules.homeManager.wayland = {
    pkgs,
    lib,
    ...
  }: {
    home.packages = with pkgs; [
      wl-clipboard
      pavucontrol
      brightnessctl
      playerctl
      libnotify
      cliphist
      slurp
      inotify-tools
    ];

    # Noctalia handles notifications
    services.mako = {
      enable = lib.mkDefault false;
      settings = {
        actions = true;
        icon-path = "${pkgs.papirus-icon-theme}/share/icons/Papirus-Dark";
        font = "JetBrainsMono Nerd Font 10";
        width = 300;
        height = 100;
        margin = "20,30";
        padding = "10";
        anchor = "top-right";
        background-color = "#1e1e2e";
        text-color = "#cdd6f4";
        border-color = "#89b4fa";
        default-timeout = 10000;
        "urgency=low" = {
          default-timeout = 5000;
        };
        "urgency=critical" = {
          text-color = "#f38ba8";
          border-color = "#f38ba8";
          default-timeout = 20000;
        };
      };
    };
  };

  # Noctalia Greeter
  flake.modules.nixos.wayland-noctalia-greeter = {pkgs, ...}: {
    services.displayManager.noctalia-greeter = {
      enable = true;
      settings = {
        cursor.size = 24;
        keyboard.layout = "us";
        session.default = "Umbriel";
      };
      cursorTheme = {
        name = "Adwaita";
        package = pkgs.adwaita-icon-theme;
      };
    };
  };
}
