{ lib, ... }:

{
  options.my = {
    cli.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala utilitários essenciais de linha de comando.";
    };

    dev.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala toolchains e ferramentas de desenvolvimento.";
    };

    desktop.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala apps de desktop, fonte Nerd Font e fontconfig.";
    };

    media.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala players e ferramentas de mídia.";
    };

    ai.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala ferramentas de IA local (opencode, llama.cpp).";
    };

    gaming.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Instala clientes/utilitários de jogos via Nix (PrismLauncher, Moonlight, MangoHud). Steam/Wine continuam nativos da distro.";
    };
  };
}
