{ config, pkgs, lib, ... }:

{
  # Declarative Flatpak management via nix-flatpak (user installation).
  # Flathub remote and all apps are defined here; the systemd user service
  # syncs them on activation and updates weekly.
  services.flatpak = {
    enable = true;

    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
    ];

    packages = [
      "org.vinegarhq.Sober"
    ];

    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };

  home.packages = [ pkgs.flatpak ];
}
