{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.ps2.enable {
    home.packages = [ pkgs.ps2dev ];

    home.sessionVariables = {
      PS2DEV = "${pkgs.ps2dev}/ps2dev";
      PS2SDK = "${pkgs.ps2dev}/ps2dev/ps2sdk";
      GSKIT = "${pkgs.ps2dev}/ps2dev/gsKit";
    };
  };
}
