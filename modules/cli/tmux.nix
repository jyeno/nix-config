{
  flake.modules.homeManager.cli-tmux =
    { pkgs, ... }:
    {
      programs.tmux = {
        enable = true;
        prefix = "C-a";
        shell = "${pkgs.fish}/bin/fish";
        terminal = "tmux-256color";
        clock24 = true;
        historyLimit = 100000;
        keyMode = "vi";
        newSession = true;
        mouse = true;
        baseIndex = 1;
        escapeTime = 0;
        focusEvents = true;
        extraConfig = ''
          set -ag terminal-overrides ",xterm-256color:RGB,xterm-ghostty:RGB"
          set -g pane-base-index 1
          set -g renumber-windows on

          bind c new-window -c "#{pane_current_path}"
          bind | split-window -h -c "#{pane_current_path}"
          bind - split-window -v -c "#{pane_current_path}"
        '';
        plugins = with pkgs.tmuxPlugins; [
          yank
        ];
      };
    };
}
