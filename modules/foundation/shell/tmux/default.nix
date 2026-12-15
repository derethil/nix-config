{self, ...}: {
  flake.modules.homeManager.tmux = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (lib) getExe;

    refresh-env-pkg = pkgs.callPackage ./_scripts/refresh-env.nix {inherit config lib;};
    refresh-env = getExe refresh-env-pkg;
    tmux-pkg = pkgs.callPackage ./_scripts/tmux-wrapper.nix {inherit lib refresh-env;};
    continuum-status = pkgs.callPackage ./_scripts/continuum-status.nix {inherit lib;};

    remoteHosts = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir "${self}/hosts"));
    ssh-launch = getExe (pkgs.callPackage ./_scripts/ssh-launch.nix {inherit lib;});
    ssh-select = getExe (pkgs.callPackage ./_scripts/ssh-select.nix {
      inherit lib ssh-launch;
      hosts = remoteHosts;
    });

    themesDir = ./_themes;
    themeModulesDir = ./_modules;
  in {
    imports = [
      self.modules.homeManager.shell-consumer
    ];

    home.packages = [continuum-status];

    programs.tmux = {
      enable = true;
      package = tmux-pkg;
      customPaneNavigationAndResize = true;

      extraConfig = ''
        # True Color Support
        set -sa terminal-overrides ",*:Tc"

        # Undercurl Support
        set -sa terminal-overrides ',*:Smulx=\E[4::%p1%dm'

        # Underline Colors
        set -as terminal-overrides ',*:Setulc=\E[58::2::%p1%{65536}%/%d::%p1%{256}%/%{255}%&%d::%p1%{255}%&%d%;m'

        # Reload Config
        unbind r
        bind r source-file ~/.config/tmux/tmux.conf

        # Enable Mouse Support
        set -g mouse on

        # Forward wheel to apps that handle it themselves (nvim, codex, claude-code), else enter copy-mode
        bind -n WheelUpPane {
            if -F '#{||:#{pane_in_mode},#{mouse_any_flag},#{alternate_on}}' {
                send-keys -M
            } {
                copy-mode -e
            }
        }

        # Enable Yazi Image Preview
        set -g allow-passthrough on
        set -ga update-environment TERM
        set -ga update-environment TERM_PROGRAM

        # Start Windows and Panes at 1, not 0
        set -g base-index 1
        set -g pane-base-index 1
        set-window-option -g pane-base-index 1
        set-option -g renumber-windows on

        # Window Commands
        bind -T prefix w switch-client -T prefix_w
        bind -T prefix_w d kill-pane
        bind -T prefix_w m resize-pane -Z


        # Enable both sets of keybinds so a Mac on a Linux-based session can still use Mac keybinds
        # User0/User1 are custom sequences sent by Alacritty for cmd+shift+h/l
        # see modules/surfaces/lib/terminal/alacritty.nix keyboard.bindings
        set -s user-keys[0] "\e[300~"
        set -s user-keys[1] "\e[301~"
        bind -n 'User0' previous-window
        bind -n 'User1' next-window
        bind H swap-window -t -1\; select-window -t -1
        bind L swap-window -t +1\; select-window -t +1

        bind -n M-H previous-window
        bind -n M-L next-window
        bind -n C-M-H swap-window -t -1\; select-window -t -1
        bind -n C-M-L swap-window -t +1\; select-window -t +1

        # Fix Borders for Two Panes
        set -g pane-border-style bg=black,fg=blue
        set -g pane-active-border-style bg=black,fg=blue

        # Cycling Layouts
        bind l next-layout

        bind e run-shell "echo '#{session_id}' > \''${XDG_RUNTIME_DIR:-/tmp}/tmux-ssh-session" \; display-popup -E -w 40% -h 20% -T "Remote Session" "${ssh-select}"

        # Open in Current Directory
        bind - split-window -v -c "#{pane_current_path}"
        bind | split-window -h -c "#{pane_current_path}"
        bind c new-window -c "#{pane_current_path}"

        # Copy Bindings
        bind -T copy-mode-vi v send-keys -X begin-selection
        bind -T copy-mode-vi C-v send-keys -X rectangle-toggle
        bind -T copy-mode-vi y send-keys -X copy-pipe-and-cancel

        bind-key -T copy-mode-vi 'C-h' select-pane -L
        bind-key -T copy-mode-vi 'C-j' select-pane -D
        bind-key -T copy-mode-vi 'C-k' select-pane -U
        bind-key -T copy-mode-vi 'C-l' select-pane -R
      '';

      focusEvents = true;
      keyMode = "vi";

      plugins = with pkgs.tmuxPlugins; [
        sensible
        yank
        {
          extraConfig = ''
            set -g @vim_navigator_mapping_prev ""

            # Speed up pane switching in most usecases by skipping the `ps` check if the current pane is running vim or a shell
            is_vim="\
            echo '#{pane_current_command}' | grep -iqE '^@vim_navigator_pattern$' && exit 0
            echo '#{pane_current_command}' | grep -iqE '^(bash|zsh|fish)$' && exit 1
            ps -o state= -o comm= -t '#{pane_tty}' \
                | grep -iqE '^[^TXZ ]+ +@vim_navigator_pattern$'"

            set -g @vim_navigator_check "''${is_vim}"
          '';

          plugin = vim-tmux-navigator;
        }
        {
          extraConfig = ''
            set -g @fingers-key y
            set -g @fingers-hint-style "fg=green,bold"
            set -g @fingers-highlight-style "fg=yellow"
            set -g @fingers-backdrop-style "dim"
          '';

          plugin = fingers;
        }
        {
          extraConfig = "";
          plugin = pkgs.internal.tmux-power-zoom;
        }
        {
          extraConfig = ''
            set -g @fzf-url-bind 'u'
          '';

          plugin = fzf-tmux-url;
        }
        {
          extraConfig = ''
            set -g @sessionx-bind 'o'
            set -g @sessionx-zoxide-mode '${
              if config.programs.zoxide.enable
              then "on"
              else "off"
            }'
            set -g @sessionx-custom-paths "${config.home.homeDirectory}/development/personal,${config.home.homeDirectory}/development/dragonarmy"
            set -g @sessionx-custom-paths-subdirectories "true"
            set -g @sessionx-bind-kill-session 'alt-x'
          '';

          plugin = tmux-sessionx;
        }
        {
          extraConfig = ''
            set -g @theme_custom_theme_dir "${themesDir}"
            set -g @theme_custom_plugin_dir "${themeModulesDir}"
            set -g @theme_flavour "gruvbox-material"
            set -g status-interval 1

            set -g @theme_window_right_separator "█ "
            set -g @theme_window_number_position "right"
            set -g @theme_window_middle_separator " | "
            set -g @theme_window_default_fill "none"
            set -g @theme_window_current_fill "all"
            set -g @theme_window_default_text "#W"
            set -g @theme_window_current_text "#W"

            set -g @theme_window_current_color "#{thm_bg_bright}"
            set -g @theme_window_current_background "#{thm_bg}"

            set -g @theme_status_modules_right "directory continuum session host"
            set -g @theme_directory_text "#( echo #{pane_current_path} | sed 's|$HOME|~|' | rev | cut -d'/' -f-3 | rev )"
          '';

          plugin = pkgs.internal.tmux-theme;
        }
        {
          extraConfig = ''
            set -g @resurrect-dir "${config.xdg.stateHome}/tmux/resurrect"
            set -g @resurrect-processes 'false'
            set -g @resurrect-save 'S'
            set -g @resurrect-restore 'R'
          '';

          plugin = resurrect;
        }
        {
          extraConfig = ''
            set -g @continuum-restore 'on'
            set -g @continuum-save-interval '5'
          '';

          plugin = continuum;
        }
      ];

      prefix = "C-Space";
      shell = "/run/current-system/sw/bin/${baseNameOf (getExe config.shell.defaultShell)}";
      terminal = "tmux-256color";
    };
  };
}
