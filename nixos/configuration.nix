{ config, pkgs, lib, inputs, self, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # Xlibre replaces xorg-server and X11 drivers; firefox-nightly overlay and
  # the repo's own overlay provide firefox-nightly-bin, brave-origin-nightly-bin
  # and ps2dev.
  nixpkgs.overlays = [
    inputs.firefox-nightly.overlays.default
    self.overlays.default
    (import "${inputs.xlibre-nixos}/overlay.nix")
  ];

  nixpkgs.config = {
    allowUnfree = true;
    nvidia.acceptLicense = true;
    # Some desktop packages still pull gtk2, marked broken in nixpkgs 27.05.
    problems.handlers."gtk+".broken = "warn";
  };

  # --- Boot / firmware -----------------------------------------------------
  boot.loader = {
    efi.canTouchEfiVariables = true;
    limine = {
      enable = true;
      maxGenerations = 3;
    };
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [
    "mitigations=off"
    "nowatchdog"
    "init_on_alloc=0"
    "init_on_free=0"
    "audit=0"
    "console=tty0"
    "console=ttyS0,115200"
  ];
  boot.blacklistedKernelModules = [ "nouveau" ];

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  # --- Locale / network ----------------------------------------------------
  networking.hostName = "renan";
  networking.networkmanager.enable = true;

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";
  console.keyMap = "br-abnt2";

  # --- Graphics / Xlibre / Cinnamon on Xorg --------------------------------
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.nvidia = {
    modesetting.enable = true;
    open = false;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_470;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  services.xserver = {
    enable = true;
    videoDrivers = [ "nvidia" ];
    xkb = {
      layout = "br";
      model = "abnt2";
      options = "terminate:ctrl_alt_bksp";
    };
    displayManager.lightdm.enable = true;
  };

  services.displayManager.defaultSession = "cinnamon";
  services.desktopManager.cinnamon.enable = true;
  services.cinnamon.apps.enable = true;

  # --- User apps managed at system level -----------------------------------
  programs.steam.enable = true;
  services.flatpak.enable = true;
  programs.dconf.enable = true;

  # --- PS2DEV toolchain + Rustup (also installed in the Home Manager profile)
  environment.systemPackages = [
    pkgs.gcc
    pkgs.clang-only
    pkgs.clang-tools
    pkgs.ps2dev
    pkgs.rustup
  ];
  environment.sessionVariables = {
    PS2DEV = "${pkgs.ps2dev}/ps2dev";
    PS2SDK = "${pkgs.ps2dev}/ps2dev/ps2sdk";
    GSKIT = "${pkgs.ps2dev}/ps2dev/gsKit";
    RUSTUP_HOME = "/home/renan/.rustup";
    CARGO_HOME = "/home/renan/.cargo";
  };

  # --- User -----------------------------------------------------------------
  users.users.renan = {
    isNormalUser = true;
    description = "Renan";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "input"
    ];
    shell = pkgs.bashInteractive;
    # Change immediately after first login with: passwd
    initialPassword = "changeme";
  };

  # --- Nix / Home Manager ---------------------------------------------------
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  nix.optimise.automatic = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    sharedModules = [
      inputs.nix-flatpak.homeManagerModules.nix-flatpak
    ];
    users.renan = {
      imports = [ ../home.nix ];
      my = {
        isNixOS.enable = true;
        gaming.steam.enable = false; # programs.steam is enabled above
      };
    };
  };

  system.stateVersion = "26.11";
}
