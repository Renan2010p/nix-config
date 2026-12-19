{ config, pkgs, lib, inputs, self, modulesPath, ... }:

{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-graphical-base.nix"
  ];

  nixpkgs.overlays = [
    inputs.firefox-nightly.overlays.default
    self.overlays.default
    (import "${inputs.xlibre-nixos}/overlay.nix")
  ];

  nixpkgs.config = {
    allowUnfree = true;
    problems.handlers."gtk+".broken = "warn";
  };

  # --- Live system identity ---------------------------------------------------
  networking.hostName = "nixos-renan-live";

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";
  console.keyMap = "br-abnt2";

  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # installation-cd-graphical-base enables the VMware guest by default, which
  # pulls xf86-input-vmmouse (not needed on the live ISO and broken with GCC 16).
  virtualisation.vmware.guest.enable = lib.mkForce false;

  # --- Xlibre + Cinnamon on Xorg + LightDM autologin --------------------------
  services.xserver = {
    enable = true;
    # Generic drivers for the live ISO (works on Intel/AMD/NVIDIA/QEMU/VMware).
    videoDrivers = [
      "modesetting"
      "amdgpu"
      "nouveau"
      "fbdev"
    ];
    xkb = {
      layout = "br";
      model = "abnt2";
      options = "terminate:ctrl_alt_bksp";
    };
    displayManager.lightdm.enable = true;
  };

  services.displayManager = {
    defaultSession = "cinnamon";
    autoLogin = {
      enable = true;
      user = "renan";
    };
  };

  services.desktopManager.cinnamon.enable = true;
  services.cinnamon.apps.enable = true;

  # --- Live user --------------------------------------------------------------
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
    initialHashedPassword = "";
  };

  security.sudo.wheelNeedsPassword = lib.mkForce false;
  services.getty.autologinUser = lib.mkForce "renan";
  services.getty.helpLine = lib.mkForce ''
    NixOS live (nix-config) — user "renan" (passwordless sudo).
    The repository is available on the ISO at /iso/nix-config.
  '';

  # --- Same apps/toolchains as the installed system ---------------------------
  programs.steam.enable = true;
  services.flatpak.enable = true;
  programs.dconf.enable = true;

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

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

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

  # --- ISO image --------------------------------------------------------------
  isoImage = {
    edition = "cinnamon";
    volumeID = "nixos-renan-live";
    compressImage = false;
    squashfsCompression = "zstd -Xcompression-level 6";
    # Include this repository in the ISO root (available at /iso/nix-config).
    contents = [
      {
        source = self;
        target = "nix-config";
      }
    ];
  };

  system.stateVersion = "26.11";
}
