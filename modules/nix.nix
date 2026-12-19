{ config, pkgs, lib, ... }:

{
  # Faz o Home Manager funcionar bem fora do NixOS (Arch, Debian, Fedora...):
  # XDG_DATA_DIRS, variáveis de sessão, integração com bash.
  targets.genericLinux.enable = true;

  # Usado para validar o nix.conf gerado e pelo serviço de GC.
  nix.package = pkgs.nix;

  # Configuração do cliente Nix (~/.config/nix/nix.conf).
  # As opções de build (max-jobs, cores, auto-optimise-store) ficam no
  # /etc/nix/nix.conf do sistema, aplicadas pelo bootstrap.sh.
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

  # Coleta de lixo automática dos perfis do usuário (systemd timer semanal).
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
    randomizedDelaySec = "1h";
  };

  # Deduplicação mensal do store (complementa o auto-optimise-store do daemon).
  systemd.user.services.nix-optimise = {
    Unit.Description = "Otimiza o store do Nix (deduplicação)";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.nix}/bin/nix-store --optimise";
    };
  };

  systemd.user.timers.nix-optimise = {
    Unit.Description = "Otimização mensal do store do Nix";
    Timer = {
      OnCalendar = "monthly";
      Persistent = true;
      RandomizedDelaySec = "1h";
      Unit = "nix-optimise.service";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
