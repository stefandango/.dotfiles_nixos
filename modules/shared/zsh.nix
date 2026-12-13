{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    bat
    lsd
    oh-my-posh
    fzf
    # ripgrep provided system-wide via modules/shared/system.nix
    lazygit
    neovim-unwrapped
    fd
    tree-sitter
    gh
    codex
    tokei
    tealdeer
    dix   # closure diff; nixswitch shows one before activating
    #opencode
  ];

  home.file = {
    "Scripts/tmux-sessionizer" = {
      source = ../scripts/tmux-sessionizer;
      executable = true;
    };

    "Scripts/herdr-sessionizer" = {
      source = ../scripts/herdr-sessionizer;
      executable = true;
    };

    "Scripts/wt" = {
      source = ../scripts/wt;
      executable = true;
    };

    # Claude Code status line. Only the script is linked: ~/.claude/settings.json
    # must stay a plain writable file (Claude Code rewrites it), and points here
    # via "statusLine": {"type": "command", "command": "~/.claude/statusline.sh"}.
    ".claude/statusline.sh" = {
      source = ../scripts/claude-statusline;
      executable = true;
    };

    "Scripts/projstats" = {
      source = ../scripts/projstats;
      executable = true;
    };

    "Scripts/nixswitch" = {
      source = ../scripts/nixswitch;
      executable = true;
    };

    "Scripts/nixup" = {
      source = ../scripts/nixup;
      executable = true;
    };

    "Scripts/tmux-battery" = {
      source = ../scripts/tmux-battery;
      executable = true;
    };

    "Scripts/checkport" = {
      source = ../scripts/checkport;
      executable = true;
    };

    "Scripts/killport" = {
      source = ../scripts/killport;
      executable = true;
    };

    "Scripts/serve" = {
      source = ../scripts/serve;
      executable = true;
    };

    "Scripts/json" = {
      source = ../scripts/json;
      executable = true;
    };

    "Scripts/copy" = {
      source = ../scripts/copy;
      executable = true;
    };

    "Scripts/paste" = {
      source = ../scripts/paste;
      executable = true;
    };

    "Scripts/copypath" = {
      source = ../scripts/copypath;
      executable = true;
    };

    "Scripts/clipwatch" = {
      source = ../scripts/clipwatch;
      executable = true;
    };

    "Scripts/clipclear" = {
      source = ../scripts/clipclear;
      executable = true;
    };

    "Scripts/clipshow" = {
      source = ../scripts/clipshow;
      executable = true;
    };

    "Scripts/myip" = {
      source = ../scripts/myip;
      executable = true;
    };

    "Scripts/localip" = {
      source = ../scripts/localip;
      executable = true;
    };

    "Scripts/speedtest" = {
      source = ../scripts/speedtest;
      executable = true;
    };

    "Scripts/netinfo" = {
      source = ../scripts/netinfo;
      executable = true;
    };

    "Scripts/nixclean" = {
      source = ../scripts/nixclean;
      executable = true;
    };

    "Scripts/nixgen" = {
      source = ../scripts/nixgen;
      executable = true;
    };

    "Scripts/nixsearch" = {
      source = ../scripts/nixsearch;
      executable = true;
    };

    "Scripts/nixinfo" = {
      source = ../scripts/nixinfo;
      executable = true;
    };

    "Scripts/nixvalidate" = {
      source = ../scripts/nixvalidate;
      executable = true;
    };

    "Scripts/nixworkarounds" = {
      source = ../scripts/nixworkarounds;
      executable = true;
    };

    "Scripts/tmux-quit" = {
      source = ../scripts/tmux-quit;
      executable = true;
    };

    "Scripts/nixhome" = {
      source = ../scripts/nixhome;
      executable = true;
    };

    "Scripts/tailscale-up" = {
      source = ../scripts/tailscale-up;
      executable = true;
    };

    # Palette is static, unlike kitty and tmux which matugen regenerates from
    # the wallpaper. Not an oversight: the config is dense with Go templates
    # ({{ .HEAD }}, {{ if gt .Ahead 0 }}...) and matugen's engine parses {{ }}
    # itself with no raw-block escape, so rendering it through matugen would
    # mean deleting every segment template. The greys here are picked to match
    # scheme-neutral output; the red/yellow/green are the same muted semantic
    # colours as kitty's ANSI ramp. It will drift if the wallpaper moves far,
    # which is the accepted cost.
    ".config/oh-my-posh/ohmyposhv3-v2.json" = {
      source = ../config/ohmyposhv3-v2.json;
    };

    ".omnisharp/omnisharp.json" = {
      source = ../config/omnisharp.json;
    };

    ".config/lsd/colors.yaml" = {
      source = ../config/lsdtheme.yaml;
    };

    ".config/lsd/config.yaml" = {
      source = ../config/lsdconfig.yaml;
    };
  };

  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    shellAliases = {
      ls = "lsd";
      la = "lsd -al";
      ll = "lsd -l";

      # File management enhancements
      ".." = "cd ..";
      "..." = "cd ../..";
      "...." = "cd ../../..";
      cdtemp = "cd $(mktemp -d)";
      backup = "cp \"$1\" \"$1.backup.$(date +%Y%m%d_%H%M%S)\"";

      # Quick directory shortcuts
      dev = "cd ~/Dev";
      dots = "cd ~/.dotfiles";
      nas = "cd /mnt/piserver";

      # herdr agent-multiplexer project picker (sibling of tmux-sessionizer)
      herd = "herdr-sessionizer";

      # Zoxide shortcuts (smarter cd)
      z = "zoxide";
      zi = "zoxide query -i";  # Interactive selection

      # Smart Nix helpers
      nixtest = "nix flake check ~/.dotfiles";

      # Enhanced clipboard shortcuts
      cb = "clipshow";          # Show clipboard contents
      cbw = "clipwatch";        # Watch clipboard changes
      cbc = "clipclear";        # Clear clipboard
      cbcp = "copypath";        # Copy current path

      # Quick pipe to clipboard. wl-copy, not xclip: the Linux host is a Wayland
      # desktop and only wl-clipboard is installed (modules/nixos/hyprland.nix).
      clip = if pkgs.stdenv.isDarwin then "pbcopy" else "wl-copy";
    } // (if pkgs.stdenv.isDarwin then {
      # claude alias removed - using native claude binary at ~/.local/bin/claude
      nixbuild = "nix build ~/.dotfiles#darwinConfigurations.Stefans-MacBook-Pro.system";
      nixcheck = "darwin-rebuild check --flake ~/.dotfiles#Stefans-MacBook-Pro";
    } else {
      # claude alias removed - using system claude binary
      nixbuild = "nix build ~/.dotfiles#nixosConfigurations.stefan.config.system.build.toplevel";
      nixcheck = "sudo nixos-rebuild dry-build --flake ~/.dotfiles#stefan";
    });
    autosuggestion.enable = true;
    enableCompletion = true;
    syntaxHighlighting.enable = true;
    history = {
      size = 1000;
      save = 1000;
      path = "${config.xdg.stateHome}/zsh/zsh_history";
      share = true;
      ignoreAllDups = true;
    };
    historySubstringSearch = {
      enable = true;
    };
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "sudo"
        "azure"
        "docker"
        "docker-compose"
        "colored-man-pages"
        # No "command-not-found" plugin: it sources a handler that does not exist
        # on NixOS. programs.nix-index (home/default.nix) installs the real one.
        "history"
        "copypath"
      ];
    };
    initContent = ''
      export PATH="$HOME/.local/share/npm/bin:$HOME/.local/share/cargo/bin:$HOME/.local/share/go/bin:$HOME/.local/share/dotnet/tools:$HOME/.local/bin:$HOME/Scripts:$PATH"

      # Initialize zoxide (smarter cd)
      eval "$(zoxide init zsh)"

      # Quick clipboard functions
      cpwd() { pwd | clip && echo "📋 Copied current directory to clipboard"; }
      ccat() { cat "$1" | clip && echo "📋 Copied $1 to clipboard"; }

      # llama.cpp control lives in ~/Scripts/llama (subcommands: on/off/toggle/status/logs/help)

      eval "$(oh-my-posh init zsh --config ~/.config/oh-my-posh/ohmyposhv3-v2.json)"

      # Keybindings - MUST be after oh-my-posh init and all plugin sourcing
      # Using a zle widget instead of bindkey -s for robustness
      tmux-sessionizer-widget() {
        ~/Scripts/tmux-sessionizer </dev/tty
        zle reset-prompt
      }
      zle -N tmux-sessionizer-widget
      bindkey '^f' tmux-sessionizer-widget

      # herdr (agent multiplexer) project picker — sibling of Ctrl+f.
      # Bound to Alt+f (not Ctrl+g) so it doesn't shadow Ctrl+G inside TUIs
      # like claude that own the terminal and use that chord themselves.
      # Note: this overrides zsh's default Alt+f (forward-word) binding.
      herdr-sessionizer-widget() {
        ~/Scripts/herdr-sessionizer </dev/tty
        zle reset-prompt
      }
      zle -N herdr-sessionizer-widget
      bindkey '^[f' herdr-sessionizer-widget

      # Enhanced clipboard bindings
      bindkey -s '^[c' 'clipshow\n'        # Alt+c to show clipboard
      bindkey -s '^[v' 'paste\n'           # Alt+v to paste from clipboard
      bindkey -s '^[x' 'clipclear\n'       # Alt+x to clear clipboard
    '';
  };

  programs.tmux = {
    enable = true;
    prefix = "C-a";
    baseIndex = 1;
    keyMode = "vi";
    mouse = true;
    shell = if pkgs.stdenv.isDarwin then "/bin/zsh" else "${pkgs.zsh}/bin/zsh";
    terminal = "screen-256color";
    extraConfig = ''
      # Enable 24-bit color and proper terminal support
      set-option -ga terminal-overrides ",*256col*:Tc"
      set-option -g default-terminal "screen-256color"

      # Extended keys: allow modified Enter (Shift/Ctrl+Enter) through to apps like Pi
      set -g extended-keys on
      set -g extended-keys-format csi-u
      set -as terminal-features 'xterm*:extkeys'
      set -as terminal-features 'kitty*:extkeys'

      # Increase tmux messages display duration from 750ms to 4s
      set -g display-time 4000
      set -s escape-time 0

      # Update status bar every 30 seconds for battery info
      set -g status-interval 30

      # Renumber windows automatically
      set-option -g renumber-windows on

      # Enhanced clipboard integration
      set -g set-clipboard on

      # Copy mode bindings for better clipboard integration
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi r send-keys -X rectangle-toggle

      # Platform-specific clipboard setup
      if-shell 'test "$(uname)" = "Darwin"' {
        set -s copy-command 'pbcopy'
        bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel 'pbcopy'
      } {
        if-shell 'command -v wl-copy >/dev/null 2>&1' {
          set -s copy-command 'wl-copy'
          bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel 'wl-copy'
        } {
          if-shell 'command -v xclip >/dev/null 2>&1' {
            set -s copy-command 'xclip -selection clipboard'
            bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel 'xclip -selection clipboard'
          }
        }
      }

      # Quick paste binding
      bind-key ] paste-buffer
      bind-key p paste-buffer

      # Easier and faster switching between next/prev window
      bind C-p previous-window
      bind C-n next-window
      bind-key -r f run-shell "tmux neww ~/Scripts/tmux-sessionizer"

      # Smart quit using tmux-quit script
      bind-key X run-shell '~/Scripts/tmux-quit'

      # Static fallback palette: macOS (no matugen) and the window before the
      # first matugen run. On Linux the source-file at the end of this block
      # overrides every colour below from the DMS wallpaper.
      set -g status-position bottom
      set -g status-justify centre
      set -g status-style bg=default,fg=#c6c6cd
      set -g status-left-length 80
      set -g status-right-length 80

      # Minimal left status: just session name
      set -g status-left "#[fg=#6f8fb3,bold] #S #[fg=#6a6a73]│ "

      # Right status: battery, path and time
      set -g status-right "#(~/Scripts/tmux-battery) #[fg=#6a6a73]│ #[fg=#6a6a73]#{b:pane_current_path} #[fg=#6a6a73]│ #[fg=#6f8fb3]%H:%M"

      # Cleaner window status
      set -g window-status-style fg=#6a6a73,bg=default
      set -g window-status-current-style fg=#6f8fb3,bg=default,bold
      set -g window-status-format " #I #W#{?window_zoomed_flag,󰊓,} "
      set -g window-status-current-format " #I #W#{?window_zoomed_flag,󰊓,} "

      # Light pane borders
      set -g pane-border-style fg=#4a4a52
      set -g pane-active-border-style fg=#6f8fb3
      set -g pane-border-status off

      # Subtle message styling
      set -g message-style bg=#6f8fb3,fg=#131316,bold
      set -g message-command-style bg=#6f8fb3,fg=#131316,bold

      # Light copy mode
      set -g mode-style bg=#6f8fb3,fg=#131316,bold

      # Clock styling
      set -g clock-mode-colour #6f8fb3
      set -g clock-mode-style 24

      # Pane indicators
      set -g display-panes-active-colour #6f8fb3
      set -g display-panes-colour #6a6a73
      set -g display-panes-time 1500

      # Colours from matugen, regenerated on every wallpaper change. -q so this
      # is a no-op on macOS and before the first run. Must come last: tmux is
      # last-write-wins, so this is what makes it an override.
      source-file -q ~/.config/tmux/dank-colors.conf
    '';
  };
}
