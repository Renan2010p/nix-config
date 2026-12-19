{ config, pkgs, lib, ... }:

{
  # Makes the standalone Home Manager work well outside NixOS (Arch, Debian, Fedora...).
  # On NixOS the OS already provides all of this, so it is disabled.
  targets.genericLinux.enable = !config.my.isNixOS.enable;

  # Used to validate the generated nix.conf and by the GC service.
  # On NixOS, the NixOS module already sets this option.
  nix.package = lib.mkIf (!config.my.isNixOS.enable) pkgs.nix;

  # Nix client configuration (~/.config/nix/nix.conf).
  # Build options (max-jobs, cores, auto-optimise-store) live in the
  # system /etc/nix/nix.conf, applied by bootstrap.sh.
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    warn-dirty = false;
    keep-outputs = true;
    keep-derivations = true;
    keep-going = true;
    fallback = true;
    connect-timeout = 5;
    download-attempts = 3;
    http-connections = 25;

    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
    ];

    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  # Automatic garbage collection for user profiles (weekly systemd timer).
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
    randomizedDelaySec = "1h";
  };

  # Monthly store deduplication (standalone only; NixOS uses nix.optimise.automatic).
  systemd.user.services.nix-optimise = lib.mkIf (!config.my.isNixOS.enable) {
    Unit.Description = "Optimize the Nix store (deduplication)";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.nix}/bin/nix-store --optimise";
    };
  };

  systemd.user.timers.nix-optimise = lib.mkIf (!config.my.isNixOS.enable) {
    Unit.Description = "Monthly Nix store optimization";
    Timer = {
      OnCalendar = "monthly";
      Persistent = true;
      RandomizedDelaySec = "1h";
      Unit = "nix-optimise.service";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
