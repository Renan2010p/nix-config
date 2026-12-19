{ lib, ... }:

{
  options.my = {
    isNixOS.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether Home Manager is running inside the NixOS configuration (disables genericLinux tweaks).";
    };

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
      description = "Install gaming clients/utilities via Nix (PrismLauncher, Moonlight, MangoHud).";
    };

    gaming.steam.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Steam from Nix (Home Manager standalone). Disable on NixOS where programs.steam is used.";
    };

    ps2.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the PS2DEV environment (R5900 ee-gcc, IOP/DVP toolchains, PS2SDK, gsKit, ps2client, ps2-packer).";
    };

    vscodium.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install VSCodium with Zig, Error Lens, Better C++ Syntax and clangd extensions.";
    };

    rust.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install rustup and provision the stable and nightly toolchains (stable as default).";
    };
  };
}
