{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.vscodium.enable {
    programs.vscodium = {
      enable = true;
      package = pkgs.vscodium;
      mutableExtensionsDir = false;

      profiles.default = {
        extensions = [
          pkgs.vscode-extensions.ziglang.vscode-zig
          pkgs.vscode-extensions.usernamehw.errorlens
          pkgs.vscode-extensions.jeff-hykin.better-cpp-syntax
          pkgs.vscode-extensions.llvm-vs-code-extensions.vscode-clangd
        ];

        userSettings = {
          # Language servers provided by Nix instead of runtime downloads.
          "clangd.path" = "${pkgs.clang-tools}/bin/clangd";
          "zig.path" = "${pkgs.zig}/bin/zig";
          "zig.zls.path" = "${pkgs.zls}/bin/zls";

          "clangd.arguments" = [
            "--background-index"
            "--clang-tidy"
            "--header-insertion=iwyu"
            "--completion-style=detailed"
          ];

          "zig.zls.enable" = true;
          "errorlens.enabledDiagnosticLevels" = [
            "error"
            "warning"
            "info"
          ];

          "rust-analyzer.check.command" = "clippy";

          "editor.fontFamily" = "'JetBrainsMono Nerd Font', monospace";
          "editor.fontLigatures" = true;

          "telemetry.telemetryLevel" = "off";
          "update.mode" = "none";
          "extensions.autoUpdate" = false;
          "extensions.autoCheckUpdates" = false;
        };
      };
    };
  };
}
