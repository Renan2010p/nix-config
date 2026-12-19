{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.desktop.enable {
    home.packages = with pkgs; [
      # Browsers
      firefox-nightly-bin
      brave-origin-nightly-bin

      # Communication
      discord

      # Essential desktop apps
      gnome-calculator
      gnome-clocks
      gnome-text-editor
      gnome-system-monitor
      gnome-disk-utility
      file-roller

      # Icon font for the prompt (Starship/eza)
      nerd-fonts.jetbrains-mono
    ];

    # Allows fontconfig to see fonts installed by Nix.
    fonts.fontconfig.enable = true;

    # Default user session in LightDM: Cinnamon running on Xorg.
    home.file.".dmrc".text = ''
      [Desktop]
      Session=cinnamon
    '';
  };
}
