{ config, lib, pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
    "sr_mod"
    "btrfs"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  # Current machine layout (sda2 btrfs /, sda1 vfat /boot).
  # On a different machine, regenerate this file with `nixos-generate-config`.
  fileSystems."/" = {
    device = "/dev/disk/by-uuid/0097f154-b1b6-49be-a313-c32fc0fff4c3";
    fsType = "btrfs";
    options = [
      "compress=zstd:3"
      "ssd"
      "discard=async"
      "space_cache=v2"
      "subvol=/"
    ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/5B1B-FD44";
    fsType = "vfat";
    options = [
      "fmask=0177"
      "dmask=0077"
      "codepage=437"
      "iocharset=ascii"
      "shortname=mixed"
      "utf8"
      "errors=remount-ro"
    ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
