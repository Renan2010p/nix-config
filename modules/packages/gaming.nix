{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.gaming.enable {
    home.packages = with pkgs; [
      prismlauncher
      moonlight-qt
      mangohud
    ];
  };
}
