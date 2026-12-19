{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.cli.enable {
    home.packages = with pkgs; [
      # Network and files
      curl
      wget
      rsync
      unzip
      zip
      p7zip
      tree
      file
      less
      which

      # Monitoring and diagnostics
      fastfetch
      htop
      ncdu
      duf
      dust
      procs
      bottom

      # Search and utilities
      ripgrep
      fd
      jq
      yq-go
      trash-cli

      # Editors
      neovim
      vim
      nano
    ];
  };
}
