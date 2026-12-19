{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.my.gaming.enable {
    home.packages = lib.optionals config.my.gaming.steam.enable [
      (pkgs.steam.override {
        extraEnv = {
          LIBGL_DRIVERS_PATH = "/usr/lib/dri:/usr/lib32/dri:/run/opengl-driver/lib/dri:/run/opengl-driver-32/lib/dri";
          __EGL_VENDOR_LIBRARY_DIRS = "/usr/share/glvnd/egl_vendor.d:/run/opengl-driver/share/glvnd/egl_vendor.d:/run/opengl-driver-32/share/glvnd/egl_vendor.d";
          LIBVA_DRIVERS_PATH = "/usr/lib/dri:/usr/lib32/dri:/run/opengl-driver/lib/dri:/run/opengl-driver-32/lib/dri";
          VDPAU_DRIVER_PATH = "/usr/lib/vdpau:/usr/lib32/vdpau:/run/opengl-driver/lib/vdpau:/run/opengl-driver-32/lib/vdpau";
        };
      })
    ] ++ [
      pkgs.prismlauncher
      pkgs.moonlight-qt
      pkgs.mangohud
    ];
  };
}
