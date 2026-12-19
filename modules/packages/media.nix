{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.media.enable {
    home.packages = with pkgs; [
      ffmpeg
      mpv
      vlc
      yt-dlp
      imagemagick
    ];
  };
}
