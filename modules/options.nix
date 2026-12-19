{ lib, ... }:

{
  options.my = {
    cli.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install essential command-line utilities.";
    };

    dev.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install toolchains and development tools.";
    };

    desktop.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install desktop apps, Nerd Font and fontconfig.";
    };

    media.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install media players and tools.";
    };

    ai.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install local AI tools (opencode, llama.cpp).";
    };

    gaming.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install gaming clients/utilities via Nix (PrismLauncher, Moonlight, MangoHud). Steam/Wine stay native to the distro.";
    };
  };
}
