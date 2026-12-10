# LLM tools
{inputs, ...}: {
  flake.modules.homeManager.llms = {pkgs, ...}: {
    home.packages = [
      pkgs.codex
      pkgs.claude-code
      # Claude Desktop. FHS variant
      inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop-fhs
    ];

    programs.opencode.enable = true;

    # OpenCode's native write followed by OSC 52 can leave Ghostty's
    # clipboard stale on Wayland (anomalyco/opencode#59052).
    xdg.configFile."opencode/plugins/ghostty-clipboard/tui.ts".text = ''
      import { Plugin } from "@opencode/plugin/tui"

      export default Plugin.define({
        id: "local.ghostty-clipboard",
        setup({ renderer }) {
          if (process.env.TERM_PROGRAM !== "ghostty" || !process.env.WAYLAND_DISPLAY) return
          if (process.env.SSH_CONNECTION || process.env.SSH_TTY) return

          const copy = renderer.copyToClipboardOSC52
          if (typeof copy !== "function") return
          const original = Object.getOwnPropertyDescriptor(renderer, "copyToClipboardOSC52")

          renderer.copyToClipboardOSC52 = function (...args) {
            if (this.capabilities?.remote) return copy.apply(this, args)
            return false
          }

          return () => {
            if (original) Object.defineProperty(renderer, "copyToClipboardOSC52", original)
            else Reflect.deleteProperty(renderer, "copyToClipboardOSC52")
          }
        },
      })
    '';
  };
}
