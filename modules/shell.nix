{ config, pkgs, lib, ... }:

{
  programs.bash = {
    enable = true;
    enableCompletion = true;

    historyControl = [ "ignoreboth" ];
    historySize = 100000;
    historyFileSize = 1000000;

    shellOptions = [
      "histappend"
      "checkwinsize"
      "globstar"
      "extglob"
      "cdspell"
      "dirspell"
      "checkjobs"
    ];

    # ls/ll/la/lt/lla aliases come from the programs.eza module.
    shellAliases = {
      ".." = "cd ..";
      "..." = "cd ../..";
      grep = "grep --color=auto";
      nixgc = "nix-collect-garbage --delete-older-than 30d";
      nixopt = "nix-store --optimise";
    };
  };

  programs.starship = {
    enable = true;
    presets = [ "nerd-font-symbols" ];
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";

      directory = {
        style = "bold cyan";
        truncation_length = 4;
        truncate_to_repo = false;
      };

      git_branch.style = "bold purple";
      git_status.style = "bold red";

      cmd_duration = {
        min_time = 700;
        style = "bold yellow";
      };

      nix_shell.format = "[$symbol$state]($style) ";

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
        vimcmd_symbol = "[❮](bold green)";
      };
    };
  };

  programs.zoxide.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.fzf = {
    enable = true;
    defaultCommand = "fd --type f --hidden --exclude .git";
    defaultOptions = [
      "--height=60%"
      "--layout=reverse"
      "--border=rounded"
      "--info=inline"
    ];
  };

  programs.bat = {
    enable = true;
    config = {
      paging = "never";
      style = "numbers,changes,header,grid";
    };
  };

  programs.eza = {
    enable = true;
    icons = "auto";
    git = true;
    extraOptions = [ "--group-directories-first" ];
  };

  programs.btop = {
    enable = true;
    settings = {
      vim_keys = true;
      rounded_corners = true;
      theme_background = false;
      update_ms = 1000;
    };
  };

  programs.tmux = {
    enable = true;
    mouse = true;
    baseIndex = 1;
    escapeTime = 10;
    keyMode = "vi";
    terminal = "tmux-256color";
    extraConfig = ''
      set -g set-clipboard on
      set -g history-limit 100000
      set -as terminal-features ",*:RGB"
    '';
  };

  programs.tealdeer = {
    enable = true;
    settings.updates = {
      auto_update = true;
      auto_update_interval_hours = 168;
    };
  };
}
