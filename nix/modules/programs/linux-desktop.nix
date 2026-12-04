# Linux desktop utilities — file managers, media players, etc.
{config, inputs, ...}: {
  flake.modules.homeManager.linux-desktop = {pkgs, ...}: let
    # Apps that self-register URL schemes (Claude Desktop, nelly-connector)
    # drop a .desktop into ~/.local/share/applications but never refresh that
    # directory's mimeinfo.cache. GIO builds its scheme->app map from that
    # cache, so until it is rebuilt g_app_info_get_all_for_type() returns
    # nothing and the xdg-desktop-portal "Open With" chooser shows
    # "No Apps Available" — even though xdg-mime query default resolves fine,
    # because [Default Applications] in mimeapps.list is read separately.
    # Nothing in home-manager or NixOS regenerates the *user* cache, so we do.
    refreshDesktopDatabase = pkgs.writeShellScript "refresh-desktop-database" ''
      set -eu
      dir="$HOME/.local/share/applications"
      cache="$dir/mimeinfo.cache"
      [ -d "$dir" ] || exit 0

      # Skip when the cache already post-dates every entry. Besides avoiding
      # pointless work, this is what stops the .path unit below from
      # re-triggering on the cache file we ourselves just wrote.
      if [ -e "$cache" ] && [ -z "$(
        ${pkgs.findutils}/bin/find "$dir" -maxdepth 1 -name '*.desktop' \
          -newer "$cache" -print -quit
      )" ]; then
        exit 0
      fi

      exec ${pkgs.desktop-file-utils}/bin/update-desktop-database "$dir"
    '';
  in {
    home.packages = with pkgs; [
      android-file-transfer
      font-awesome
      btop
      vlc
      gcc
      gnumake
      cmake
      ffmpeg-headless
      gimp
      unzip
      doxx
      xleak
      dragon-drop
      handy
      wtype
      desktop-file-utils
      bitwarden-cli
    ];

    systemd.user.services.refresh-desktop-database = {
      Unit.Description = "Rebuild mimeinfo.cache in ~/.local/share/applications";
      Service = {
        Type = "oneshot";
        ExecStart = "${refreshDesktopDatabase}";
      };
      # Also run once per login, so a stale cache is corrected at session start.
      Install.WantedBy = ["default.target"];
    };

    systemd.user.paths.refresh-desktop-database = {
      Unit.Description = "Watch ~/.local/share/applications for new .desktop entries";
      Path.PathChanged = "%h/.local/share/applications";
      Install.WantedBy = ["default.target"];
    };
  };
  flake.modules.nixos.linux-desktop = {pkgs, ...}: {
    home-manager.sharedModules = [config.flake.modules.homeManager.linux-desktop];
    environment.systemPackages = [
      pkgs.appimage-run
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
    services.gvfs.enable = true;
    xdg.mime.defaultApplications."inode/directory" = ["dev.noctalia.luciole.desktop"];
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
    programs.localsend = {
      enable = true;
      openFirewall = true;
      # The pinned Flutter wrapper quotes its zlib path literally. Supply a
      # working path outside that wrapper until the upstream package is fixed.
      package = pkgs.symlinkJoin {
        name = "localsend-with-zlib";
        paths = [pkgs.localsend];
        nativeBuildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram "$out/bin/localsend_app" \
            --prefix LD_LIBRARY_PATH : "${pkgs.lib.makeLibraryPath [pkgs.zlib]}"
        '';
      };
    };
  };
}
