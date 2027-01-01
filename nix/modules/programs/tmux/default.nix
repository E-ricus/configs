# Tmux with yank and the shared configuration.
{...}: {
  flake.modules.homeManager.tmux = {pkgs, ...}: {
    programs.tmux = {
      enable = true;
      focusEvents = true;
      plugins = [
        {
          plugin = pkgs.tmuxPlugins.yank;
          extraConfig = "set -g @yank_action 'copy-pipe'";
        }
      ];
      extraConfig = builtins.readFile ./tmux.conf;
    };
  };
}
