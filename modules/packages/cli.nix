{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.cli.enable {
    home.packages = with pkgs; [
      # Rede e arquivos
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

      # Monitoramento e diagnóstico
      fastfetch
      htop
      ncdu
      duf
      dust
      procs
      bottom

      # Busca e utilitários
      ripgrep
      fd
      jq
      yq-go
      trash-cli

      # Editores
      neovim
      vim
      nano
    ];
  };
}
