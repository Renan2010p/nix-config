{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.dev.enable {
    home.packages = with pkgs; [
      # Python / Node / Go
      python3
      uv
      nodejs
      pnpm
      go

      # C / C++ / build
      gcc
      gnumake
      cmake
      meson
      ninja
      pkg-config
      gdb
      clang
      lld

      # Produtividade de desenvolvimento
      just
      hyperfine
      tokei
      shellcheck
      shfmt

      # GitHub CLI
      gh

      # Game engine: Godot 4.8-stable (última versão estável; ver pkgs.godot_4_8)
      godot_4_8
    ];
  };
}
