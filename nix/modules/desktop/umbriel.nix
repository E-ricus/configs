# Umbriel compositor with Noctalia.
{
  config,
  inputs,
  ...
}: {
  flake.modules.nixos.umbriel = {
    pkgs,
    lib,
    ...
  }: {
    imports = [
      inputs.umbriel.nixosModules.default
      config.flake.modules.nixos.wayland
      config.flake.modules.nixos.wayland-noctalia-greeter
    ];
    programs.umbriel.enable = true;
    services.displayManager.defaultSession = lib.mkDefault "umbriel";
    home-manager.sharedModules = with config.flake.modules.homeManager; [
      noctalia
      dragon-capture
      umbriel
    ];
    xdg.portal = {
      extraPortals = [inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default];
      xdgOpenUsePortal = false;
      config.umbriel = {
        default = ["umbriel" "gtk"];
        "org.freedesktop.impl.portal.FileChooser" = ["luciole" "gtk"];
        "org.freedesktop.impl.portal.Secret" = ["gnome-keyring"];
      };
    };
  };

  flake.modules.homeManager.umbriel = {
    pkgs,
    lib,
    osConfig,
    ...
  }: let
    umbriel = "${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/umbriel";
    brightness = pkgs.writeShellScript "umbriel-brightness" (builtins.readFile ./wayland/brightness-control.sh);
    screenshot = pkgs.writeShellScript "umbriel-screenshot" ''
      set -eu
      dir="$HOME/Pictures/Screenshots"
      mkdir -p "$dir"
      file="$dir/Screenshot from $(date '+%Y-%m-%d %H-%M-%S').png"
      case "''${1:-region}" in
        region)
          geometry="$(${lib.getExe pkgs.slurp})" || exit 0
          [ -n "$geometry" ] || exit 0
          ${lib.getExe pkgs.grim} -g "$geometry" "$file"
          ;;
        screen) ${lib.getExe pkgs.grim} "$file" ;;
      esac
    '';
    once = action: {
      inherit action;
      repeat = false;
    };
    locked = action: {
      inherit action;
      allow_when_locked = true;
    };
    directions = {
      H = "left";
      J = "down";
      K = "up";
      L = "right";
      Left = "left";
      Down = "down";
      Up = "up";
      Right = "right";
    };
    move = {
      left = "column-move-left";
      down = "window-move-down";
      up = "window-move-up";
      right = "column-move-right";
    };
    directionalBinds = lib.foldlAttrs (acc: key: direction:
      acc
      // {
        "Mod+${key}" = "window-focus-${direction}";
        "Mod+Shift+${key}" = move.${direction};
        "Mod+Ctrl+${key}" = "output-focus-${direction}";
        "Mod+Shift+Ctrl+${key}" = "column-move-to-output-${direction}";
      }) {}
    directions;
    workspaceBinds = lib.foldl' (acc: n: let
      key =
        if n == 10
        then "0"
        else toString n;
      workspace = toString n;
    in
      acc
      // {
          "Mod+${key}" = "workspace-switch --index ${workspace}";
          "Mod+Shift+${key}" = "column-move-to-workspace --index ${workspace}";
      }) {} (lib.range 1 10);
  in {
    imports = [inputs.umbriel.homeModules.default];
    programs.umbriel = {
      enable = true;
      settings = {
        general = {
          show_cheatsheet = false;
          autostart = ["wl-paste --watch cliphist store"];
        };
        environment = {
          ELECTRON_OZONE_PLATFORM_HINT = "auto";
          QT_WAYLAND_RECONNECT = "1";
        };
        events = {
          lid_close = "${umbriel} msg output-disable eDP-1";
          lid_open = "${umbriel} msg output-enable eDP-1";
        };
        output."eDP-1".scale = osConfig.my.display.scale;
        output."Microstep MSI G281UV CC8Q242600211" = {
          scale = 1.5;
          # Direct scanout causes failed DRM commits in fullscreen games.
          direct_scanout = false;
        };
        layout = {
          mode = "scrolling";
          gap = 8;
          extent_presets = [0.33333 0.5 0.66667];
          scrolling.default_extent_fraction = 0.5;
        };
        input = {
          middle_click_paste = false;
          keyboard = {
            layout = "us";
            options = "compose:ralt,ctrl:nocaps";
          };
          touchpad = {
            tap = true;
            natural_scroll = true;
          };
          tablet.map_to_focused_output = true;
          cursor = {
            theme = "Adwaita";
            size = 24;
          };
        };
        window_rule = [
          {
            match = {
              app_id = "firefox$";
              title = "^Picture-in-Picture$";
            };
            default_floating = true;
          }
          {
            match.app_id = "^dragon-drop$";
            default_floating = true;
            default_pinned = true;
            default_focused = false;
            default_position = {
              x = 20;
              y = 15;
              anchor = "top_right";
            };
          }
        ];
        keybinds =
          directionalBinds
          // workspaceBinds
          // {
            "Mod+Return" = once "spawn ${lib.getExe pkgs.ghostty}";
            "Mod" = once "spawn noctalia msg panel-toggle launcher";
            "Mod+Shift+D" = once "spawn ${lib.getExe pkgs.fuzzel}";
            "Mod+E" = once "spawn luciole";
            "Mod+Q" = once "window-close";
            "Mod+O" = once "overview-toggle";
            "Mod+V" = once "spawn noctalia msg panel-toggle clipboard";
            "Super+Alt+L" = once "spawn noctalia msg session lock";
            "Mod+Shift+V" = once "window-focus-switch-floating";
            "Mod+Home" = "column-focus-first";
            "Mod+End" = "column-focus-last";
            "Mod+Ctrl+Home" = "column-move-to-first";
            "Mod+Ctrl+End" = "column-move-to-last";
            "Mod+Page_Down" = "workspace-next";
            "Mod+Page_Up" = "workspace-previous";
            "Mod+U" = "workspace-previous";
            "Mod+I" = "workspace-next";
            "Mod+Ctrl+Page_Down" = "column-move-to-workspace-next";
            "Mod+Ctrl+Page_Up" = "column-move-to-workspace-previous";
            "Mod+Ctrl+U" = "column-move-to-workspace-previous";
            "Mod+Ctrl+I" = "column-move-to-workspace-next";
            "Mod+Shift+Page_Down" = "workspace-move-down";
            "Mod+Shift+Page_Up" = "workspace-move-up";
            "Mod+Shift+U" = "workspace-move-up";
            "Mod+Shift+I" = "workspace-move-down";
            "Mod+WheelDown" = {
              action = "workspace-next";
              cooldown_ms = 150;
            };
            "Mod+WheelUp" = {
              action = "workspace-previous";
              cooldown_ms = 150;
            };
            "Mod+BracketLeft" = "window-consume-or-expel-left";
            "Mod+BracketRight" = "window-consume-or-expel-right";
            "Mod+Comma" = "window-consume-from-left";
            "Mod+Period" = "window-consume-from-right";
            "Mod+R" = "window-cycle-primary-extent";
            "Mod+Shift+R" = "window-cycle-secondary-extent";
            "Mod+F" = once "window-toggle-maximize";
            "Mod+Shift+F" = once "window-toggle-fullscreen";
            "Mod+C" = "column-center";
            "Mod+Minus" = "window-modify-primary-extent -0.1";
            "Mod+Equal" = "window-modify-primary-extent +0.1";
            "Mod+Shift+Minus" = "window-modify-secondary-extent -0.1";
            "Mod+Shift+Equal" = "window-modify-secondary-extent +0.1";
            "Mod+W" = once "column-toggle-tabbed";
            "Print" = once "spawn ${screenshot} region";
            "Ctrl+Print" = once "spawn ${screenshot} screen";
            "Mod+Escape" = {
              action = "shortcuts-inhibit-toggle";
              allow_when_inhibited = true;
              repeat = false;
            };
            "Mod+Shift+E" = once "session-quit";
            "Ctrl+Alt+Delete" = once "session-quit";
            "Mod+Shift+P" = once "dpms-off";
            "Mod+G" = once "spawn ${lib.getExe pkgs.handy} --toggle-transcription";
            "Mod+Shift+G" = once "spawn ${lib.getExe pkgs.handy} --toggle-post-process";
            "XF86AudioRaiseVolume" = locked "spawn noctalia msg volume-up";
            "XF86AudioLowerVolume" = locked "spawn noctalia msg volume-down";
            "XF86AudioMute" = locked "spawn noctalia msg volume-mute";
            "XF86AudioMicMute" = once "spawn ${pkgs.wireplumber}/bin/wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
            "XF86MonBrightnessUp" = locked "spawn ${brightness} raise";
            "XF86MonBrightnessDown" = locked "spawn ${brightness} lower";
            "XF86AudioPlay" = once "spawn ${lib.getExe pkgs.playerctl} play-pause";
            "XF86AudioStop" = once "spawn ${lib.getExe pkgs.playerctl} stop";
            "XF86AudioPrev" = once "spawn ${lib.getExe pkgs.playerctl} previous";
            "XF86AudioNext" = once "spawn ${lib.getExe pkgs.playerctl} next";
          };
      };
    };
  };
}
