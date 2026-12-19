{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.desktop.enable {
    home.packages = with pkgs; [
      # Navegadores
      firefox
      brave

      # Comunicação
      discord

      # Apps de desktop essenciais
      gnome-calculator
      gnome-clocks
      gnome-text-editor
      gnome-system-monitor
      gnome-disk-utility
      file-roller

      # Fonte com ícones para o prompt (Starship/eza)
      nerd-fonts.jetbrains-mono
    ];

    # Permite ao fontconfig enxergar as fontes instaladas pelo Nix.
    fonts.fontconfig.enable = true;
  };
}
