{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.ai.enable {
    home.packages = with pkgs; [
      opencode
      llama-cpp
    ];
  };
}
