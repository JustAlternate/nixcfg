{
  config,
  lib,
  machineName ? "unknown",
  ...
}:
with lib;
let
  cfg = config.zsh;
in
{
  options.zsh = {
    hyprlandAutostart.enable = mkEnableOption "auto-start Hyprland on tty1 login";
    tmuxAutoStart.enable = mkEnableOption "auto-start tmux on shell login" // {
      default = true;
    };
  };

  config = {
    home.file.".config/zsh/themes/edvardm-custom.zsh-theme".source = ./edvardm-custom.zsh-theme;

    programs.zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      dotDir = "${config.xdg.configHome}/zsh";
      shellAliases = {
        lg = "lazygit";
        ll = "ls -la";
        nixcfg = "cd ~/nixcfg";
        ls = "eza --color=auto --icons=always";
        cd = "z";
        nvimf = "nvim $(fzf)";
        cat = "bat --paging=never";
      };
      history = {
        size = 10000;
        path = "${config.xdg.dataHome}/zsh/history";
      };
      oh-my-zsh = {
        enable = true;
        plugins = [
          "git"
          "vi-mode"
        ];
      };
      initContent = ''
        # Home Manager PATH setup runs after initContent; ensure nix profile
        # packages (tmux, etc.) are findable early.
        export PATH="$HOME/.nix-profile/bin:$PATH"

        ${optionalString cfg.hyprlandAutostart.enable ''
          # Auto-start Hyprland on TTY login — MUST run before the tmux autostart:
          # if tmux execs first, tty becomes /dev/pts/N and the /dev/tty1 check
          # below could never pass, so Hyprland would never launch.
          if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ] && command -v start-hyprland >/dev/null; then
            exec start-hyprland
          fi
        ''}

        ${optionalString cfg.tmuxAutoStart.enable ''
          # Auto-start tmux: attach to session "main" if it exists, otherwise create it.
          # Enabled in graphical terminals and SSH sessions; skipped on local Linux VTs
          # (where Hyprland owns login).
          if command -v tmux >/dev/null && [ -z "$TMUX" ] && { [ -n "$WAYLAND_DISPLAY" ] || [ -n "$SSH_CONNECTION" ]; }; then
            exec tmux new-session -A -s main
          fi
        ''}

        # kubectl completion
        command -v kubectl >/dev/null && source <(kubectl completion zsh)

        # pywal colorscheme
        [ -f "${config.home.homeDirectory}/.cache/wal/sequences" ] &&
          cat "${config.home.homeDirectory}/.cache/wal/sequences"

        # API keys (sops-managed)
        [ -r /run/secrets/llm-env ] && source /run/secrets/llm-env
        # zoxide
        command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

        # Keybindings (minimal)
        bindkey '^J' history-incremental-search-backward
        bindkey '^K' history-incremental-search-forward
        bindkey '^O' autosuggest-accept

        # Load custom theme with single spaces
        source "${config.home.homeDirectory}/.config/zsh/themes/edvardm-custom.zsh-theme"
        # Add machine name to prompt
        PROMPT="%{$fg[green]%}[${machineName}]%{$reset_color%} $PROMPT"

        # Write k8s context to cache for tmux status bar
        _k8s_cache() {
          kubectl config current-context 2>/dev/null > "/tmp/tmux-kube-context-$UID"
        }
        precmd_functions+=_k8s_cache
      '';
    };
  };
}
