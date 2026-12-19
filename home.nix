{ config, pkgs, lib, ... }:

{
  imports = [
    ./modules/options.nix
    ./modules/nix.nix
    ./modules/flatpak.nix
    ./modules/ps2dev.nix
    ./modules/rust.nix
    ./modules/vscodium.nix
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

    # Using nixpkgs unstable + Home Manager master.
    enableNixpkgsReleaseCheck = false;

    # Existing files replaced by Home Manager are saved as *.hm-backup.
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

  # Provides the `home-manager` command in the user profile.
  programs.home-manager.enable = true;

  # Enable/disable categories (see modules/options.nix).
  # my = {
  #   cli.enable = true;
  #   dev.enable = true;
  #   desktop.enable = true;
  #   media.enable = true;
  #   ai.enable = true;
  #   gaming.enable = true;
  #   ps2.enable = true;
  # };
}
