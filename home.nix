{ config, pkgs, lib, ... }:

{
  imports = [
    ./modules/options.nix
    ./modules/nix.nix
    ./modules/shell.nix
    ./modules/git.nix
    ./modules/packages/cli.nix
    ./modules/packages/dev.nix
    ./modules/packages/desktop.nix
    ./modules/packages/media.nix
    ./modules/packages/ai.nix
    ./modules/packages/gaming.nix
  ];

  home = {
    username = "renan";
    homeDirectory = "/home/renan";
    stateVersion = "26.11";

    # Estamos usando nixpkgs unstable + Home Manager master.
    enableNixpkgsReleaseCheck = false;

    # Arquivos existentes que o Home Manager for substituir viram *.hm-backup.
    backupFileExtension = "hm-backup";

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.cargo/bin"
    ];

    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      PAGER = "less";
      LESS = "-R";
    };
  };

  # Fornece o comando `home-manager` no perfil do usuário.
  programs.home-manager.enable = true;

  # Liga/desliga categorias de pacotes (veja modules/options.nix).
  # my = {
  #   cli.enable = true;
  #   dev.enable = true;
  #   desktop.enable = true;
  #   media.enable = true;
  #   ai.enable = true;
  #   gaming.enable = true;
  # };
}
