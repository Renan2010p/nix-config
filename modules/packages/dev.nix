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
      clang-only
      clang-tools
      lld

      # Zig + language server (for the VSCodium Zig extension)
      zig
      zls

      # Development productivity
      just
      hyperfine
      tokei
      shellcheck
      shfmt

      # GitHub CLI
      gh

      # Game engine: Godot 4.8-stable (latest stable release; see pkgs.godot_4_8)
      godot_4_8
    ];
  };
}
