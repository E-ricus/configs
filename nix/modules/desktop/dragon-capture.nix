# dragon-drop integration for captures.
#
{self, ...}: {
  # ── Capture watcher ──
  perSystem = {pkgs, ...}: let
    inherit (pkgs) lib;

    dragon = pkgs.dragon-drop.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          (pkgs.writeText "dragon-drop-exit-after-success.patch" ''
            --- a/dragon.c
            +++ b/dragon.c
            @@ -18,6 +18,9 @@
             #include <gtk/gtk.h>
             #include <gdk/gdk.h>
             #include <gdk/gdkkeysyms.h>
            +#ifdef GDK_WINDOWING_WAYLAND
            +#include <gdk/gdkwayland.h>
            +#endif
             #include <gio/gio.h>
             #include <stdio.h>
             #include <stdlib.h>
            @@ -137,8 +140,22 @@ void drag_end(GtkWidget *widget, GdkDragContext *context, gpointer user_data) {
                     if (action_str[0] == 'i')
                         free(action_str);
                 }
            -    if (and_exit)
            +}
            +
            +static void drag_finished(GdkDragContext *context, gpointer user_data) {
            +    gboolean succeeded = gdk_drag_drop_succeeded(context);
            +#ifdef GDK_WINDOWING_WAYLAND
            +    // Wayland emits dnd-finished on success, but GDK's drop status is always false.
            +    if (GDK_IS_WAYLAND_DISPLAY(gdk_display_get_default()))
            +        succeeded = TRUE;
            +#endif
            +    if (succeeded)
                     gtk_main_quit();
             }

            +static void drag_begin(GtkWidget *widget, GdkDragContext *context, gpointer user_data) {
            +    if (and_exit)
            +        g_signal_connect(context, "dnd-finished", G_CALLBACK(drag_finished), NULL);
            +}
            +
             void add_uri(char *uri) {
            @@ -177,4 +194,6 @@ GtkButton *add_button(char *label, struct draggable_thing *dragdata, int type) {
                 g_signal_connect(GTK_WIDGET(button), "clicked",
                         G_CALLBACK(button_clicked), dragdata);
            +    g_signal_connect(GTK_WIDGET(button), "drag-begin",
            +            G_CALLBACK(drag_begin), NULL);
                 g_signal_connect(GTK_WIDGET(button), "drag-end",
                         G_CALLBACK(drag_end), dragdata);
            @@ -439,4 +458,6 @@ void create_all_button() {
                 g_signal_connect(GTK_WIDGET(all_button), "drag-data-get",
                         G_CALLBACK(drag_data_get), &fake_dragdata);
            +    g_signal_connect(GTK_WIDGET(all_button), "drag-begin",
            +            G_CALLBACK(drag_begin), NULL);
                 g_signal_connect(GTK_WIDGET(all_button), "drag-end",
                         G_CALLBACK(drag_end), &fake_dragdata);
          '')
        ];
    });
    dragonExe = lib.getExe dragon;
    inotifyExe = "${pkgs.inotify-tools}/bin/inotifywait";
  in {
    packages = {
      # Watches the capture directories; launches dragon-drop for each new file.
      dragon-capture-watch = pkgs.writeShellApplication {
        name = "dragon-capture-watch";
        runtimeInputs = [pkgs.inotify-tools dragon pkgs.coreutils];
        text = ''
          # Directories to watch. Missing ones are created so inotify can attach.
          screenshot_dir="''${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
          recording_dir="''${RECORDING_DIR:-$HOME/Videos/Recordings}"
          mkdir -p "$screenshot_dir" "$recording_dir"

          launch_dragon() {
            file="$1"
            # Ignore partials / hidden temp files written by the capture tools.
            base="$(basename "$file")"
            case "$base" in
              .*|*.tmp|*.part|*.crdownload) return 0 ;;
            esac
            # Recordings finalize slightly after the event fires; wait for a
            # non-empty, size-stable file before handing it to dragon-drop.
            for _ in 1 2 3 4 5 6 7 8 9 10; do
              [ -s "$file" ] || { sleep 0.3; continue; }
              size1=$(stat -c %s "$file" 2>/dev/null || echo 0)
              sleep 0.3
              size2=$(stat -c %s "$file" 2>/dev/null || echo 0)
              [ "$size1" = "$size2" ] && break
            done
            [ -s "$file" ] || return 0
            # The patched Dragon closes only after a successful drop.
            ${dragonExe} --and-exit --on-top "$file" &
          }

          # -m: monitor continuously. close_write catches locally written files;
          # moved_to catches atomic renames (tool writes tmp then renames).
          ${inotifyExe} -m -q \
            -e close_write -e moved_to \
            --format '%w%f' \
            "$screenshot_dir" "$recording_dir" \
          | while IFS= read -r path; do
              case "$path" in
                *.png|*.jpg|*.jpeg|*.mp4|*.mkv|*.webm|*.gif) launch_dragon "$path" ;;
              esac
            done
        '';
      };

    };
  };

  # ── Aspect: user service that runs the watcher for the graphical session ──
  flake.modules.homeManager.dragon-capture = {pkgs, ...}: let
    watch = self.packages.${pkgs.stdenv.hostPlatform.system}.dragon-capture-watch;
  in {
    systemd.user.services.dragon-capture-watch = {
      Unit = {
        Description = "Launch dragon-drop for new screenshots/recordings";
        PartOf = ["graphical-session.target"];
        After = ["graphical-session.target"];
      };
      Service = {
        Type = "simple";
        ExecStart = "${watch}/bin/dragon-capture-watch";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
