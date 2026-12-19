#!/usr/bin/env bash
# NixOS ISO installer + post-install setup for this flake.
# Wipes the selected disk, installs NixOS (nixosConfigurations.renan),
# generates hardware-configuration.nix, copies the repo to /home/renan/nix-config,
# links /etc/nixos to it and sets the initial user password.
#
# Usage (from a NixOS installer ISO, as root):
#   ./setup.sh [--disk /dev/sdX] [--yes]
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_REPO="/mnt/home/renan/nix-config"
HOST_CONFIG="renan"
TARGET_USER="renan"

DISK=""
ASSUME_YES=0

ok()   { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: sudo ./setup.sh [--disk /dev/sdX] [--yes]

  --disk <device>   Target disk to wipe and install NixOS on.
  --yes             Skip the interactive confirmations (still wipes the disk!).
  -h, --help        Show this help.

Run this from a NixOS installer ISO (UEFI mode) with network access.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --disk)
      [ $# -ge 2 ] || die "--disk requires a device path"
      DISK="$2"
      shift 2
      ;;
    --disk=*)
      DISK="${1#--disk=}"
      shift
      ;;
    --yes|-y)
      ASSUME_YES=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown option: $1 (use --help)"
      ;;
  esac
done

[ "$(id -u)" -eq 0 ] || die "Run as root (sudo ./setup.sh)."
[ -d /sys/firmware/efi ] || die "This configuration uses Limine UEFI; boot the ISO in UEFI mode."
[ "$(uname -m)" = "x86_64" ] || die "Only x86_64 is supported."

for cmd in parted partprobe mkfs.fat mkfs.btrfs lsblk blkid nixos-install nixos-generate-config nixos-enter; do
  command -v "$cmd" >/dev/null 2>&1 || die "Missing required command '$cmd'. Boot the NixOS installer ISO (not a minimal rescue shell)."
done

# --- Network check -----------------------------------------------------------
if ! curl -fsI --max-time 10 https://cache.nixos.org >/dev/null 2>&1; then
  warn "No internet access detected (cache.nixos.org unreachable)."
  warn "NixOS installation needs network to fetch flake inputs and packages."
  if [ "$ASSUME_YES" -ne 1 ]; then
    read -rp "Configure networking now (e.g. nmtui / iwctl) and press Enter to continue, or Ctrl-C to abort... " _
  fi
fi

# --- Pick and validate target disk ------------------------------------------
if [ -z "$DISK" ]; then
  echo
  echo "Available disks:"
  lsblk -d -o NAME,SIZE,TYPE,MODEL,TRAN
  echo
  read -rp "Target disk to ERASE and install NixOS on (e.g. /dev/sda): " DISK
fi
[ -b "$DISK" ] || die "'$DISK' is not a block device."
DISK="$(readlink -f "$DISK")"

if [ "$(lsblk -dno TRAN "$DISK" 2>/dev/null | tr -d '[:space:]')" = "usb" ]; then
  die "Refusing to erase USB disk '$DISK' (likely your installer media). Pick an internal disk."
fi

if [ "$ASSUME_YES" -ne 1 ]; then
  echo
  echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
  echo " WARNING: ALL DATA ON $DISK WILL BE DESTROYED (GPT + ESP + Btrfs)!"
  echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
  read -rp "Type the full disk path ($DISK) to confirm: " confirm
  [ "$confirm" = "$DISK" ] || die "Confirmation did not match; aborted."
fi

# Make sure nothing from the target disk is mounted.
swapoff -a >/dev/null 2>&1 || true
for mp in $(lsblk -nr -o MOUNTPOINT "$DISK" | grep -v '^$' || true); do
  umount -R "$mp" >/dev/null 2>&1 || die "Could not unmount $mp from $DISK."
done

# --- Partition + format ------------------------------------------------------
PART_PREFIX="$DISK"
if [[ "$DISK" =~ [0-9]$ ]]; then
  PART_PREFIX="${DISK}p"
fi
ESP="${PART_PREFIX}1"
ROOT="${PART_PREFIX}2"

ok "Partitioning $DISK (1 GiB ESP + Btrfs root)..."
wipefs -a "$DISK" >/dev/null 2>&1 || true
parted -s "$DISK" mklabel gpt
parted -s "$DISK" mkpart ESP fat32 1MiB 1025MiB
parted -s "$DISK" set 1 esp on
parted -s "$DISK" mkpart nixos btrfs 1025MiB 100%
partprobe "$DISK" >/dev/null 2>&1 || true
udevadm settle >/dev/null 2>&1 || true

for _ in $(seq 1 30); do
  [ -b "$ESP" ] && [ -b "$ROOT" ] && break
  sleep 0.5
done
[ -b "$ESP" ] && [ -b "$ROOT" ] || die "Partitions $ESP / $ROOT did not appear."

ok "Formatting $ESP (FAT32, label boot) and $ROOT (Btrfs, label nixos)..."
mkfs.fat -F 32 -n boot "$ESP" >/dev/null
mkfs.btrfs -f -L nixos "$ROOT" >/dev/null

# --- Mount -------------------------------------------------------------------
ok "Mounting target at /mnt..."
umount -R /mnt >/dev/null 2>&1 || true
mkdir -p /mnt
mount -o compress=zstd:3,noatime,ssd,discard=async,space_cache=v2 "$ROOT" /mnt
mkdir -p /mnt/boot
mount "$ESP" /mnt/boot

# --- Copy repo + generate hardware configuration ----------------------------
ok "Copying nix-config to $TARGET_REPO..."
mkdir -p /mnt/home/renan
rm -rf "$TARGET_REPO"
mkdir -p "$TARGET_REPO"
cp -a "$REPO_DIR/." "$TARGET_REPO/"

ok "Generating hardware-configuration.nix for this machine..."
nixos-generate-config --root /mnt
cp /mnt/etc/nixos/hardware-configuration.nix "$TARGET_REPO/nixos/hardware-configuration.nix"
# /etc/nixos will point to the repo after installation.
rm -rf /mnt/etc/nixos

chown -R 1000:1000 /mnt/home/renan

# Make sure the regenerated hardware-configuration.nix is visible to the flake
# (relevant when the copied repo is a Git checkout).
if [ -d "$TARGET_REPO/.git" ]; then
  git -C "$TARGET_REPO" add -A >/dev/null 2>&1 || true
fi

# --- Password ----------------------------------------------------------------
USER_PASSWORD=""
if [ "$ASSUME_YES" -ne 1 ]; then
  while true; do
    read -rsp "New password for user '$TARGET_USER': " USER_PASSWORD
    echo
    read -rsp "Retype password: " USER_PASSWORD2
    echo
    if [ -n "$USER_PASSWORD" ] && [ "$USER_PASSWORD" = "$USER_PASSWORD2" ]; then
      break
    fi
    warn "Passwords are empty or do not match; try again."
  done
fi

# --- Install -----------------------------------------------------------------
ok "Installing NixOS (nixos-install --flake $TARGET_REPO#$HOST_CONFIG)..."
ok "This downloads packages and builds ps2dev/Xlibre; it can take a while."
export NIX_CONFIG="experimental-features = nix-command flakes
warn-dirty = false"
nixos-install --flake "$TARGET_REPO#$HOST_CONFIG" --no-root-passwd

# --- Post-install configuration ---------------------------------------------
ok "Linking /etc/nixos to /home/renan/nix-config..."
ln -s /home/renan/nix-config /mnt/etc/nixos

if [ -n "$USER_PASSWORD" ]; then
  if printf '%s:%s\n' "$TARGET_USER" "$USER_PASSWORD" | nixos-enter --root /mnt -c 'chpasswd' >/dev/null 2>&1; then
    ok "Password set for '$TARGET_USER'."
  else
    warn "Could not set the password automatically; initial password is 'changeme' (run 'passwd' after login)."
  fi
fi

sync
umount -R /mnt >/dev/null 2>&1 || warn "Could not unmount /mnt cleanly; unmount manually before rebooting."

ok "NixOS installation complete!"
cat <<EOF

Summary:
  - System:        nixosConfigurations.$HOST_CONFIG (flake installed at /home/renan/nix-config)
  - /etc/nixos:    symlink -> /home/renan/nix-config (so 'sudo nixos-rebuild switch' works)
  - User:          $TARGET_USER (groups: wheel, networkmanager, video, audio, input)
  - Desktop:       Xlibre + Cinnamon on Xorg via LightDM
  - Compilers:     gcc, clang/clangd, zig/zls, rustup (stable + nightly), PS2DEV (ee-gcc R5900, IOP, DVP, PS2SDK, gsKit)
  - Flatpak/Sober: managed by nix-flatpak (user installation)
  - Bootloader:    Limine (UEFI)

Remove the installation media (ISO/USB) and reboot.
After logging in as '$TARGET_USER':
  sudo nixos-rebuild switch                 # default flake /etc/nixos#renan
  ee-gcc --version
  rustup toolchain list                     # stable (default), nightly
  clang --version && gcc --version
EOF

if [ "$ASSUME_YES" -eq 1 ]; then
  ok "Rebooting in 5 seconds..."
  sleep 5
  reboot
else
  read -rp "Reboot now? [y/N] " answer
  if [[ "$answer" =~ ^[Yy]$ ]]; then
    reboot
  fi
fi
