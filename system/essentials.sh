#!/usr/bin/env bash
# Native layer (outside Nix): Cinnamon on Xorg + LightDM, Xlibre (Arch), Steam,
# Flatpak + Sober and package optimizations (pacman/paccache).
set -euo pipefail

TARGET_USER="${TARGET_USER:-$(id -un)}"
PACMAN_BACKUP_DONE=0

ok()   { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Run as a normal user (not as root). The script uses sudo."
command -v sudo >/dev/null 2>&1 || die "sudo not found."
getent passwd "$TARGET_USER" >/dev/null 2>&1 || die "User '$TARGET_USER' does not exist."

# shellcheck disable=SC1091
. /etc/os-release
DISTRO_ID="${ID:-unknown}"
DISTRO_LIKE="${ID_LIKE:-}"
PRETTY="${PRETTY_NAME:-$DISTRO_ID}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

sudo -v

backup_pacman_conf() {
  if [ "$PACMAN_BACKUP_DONE" -eq 0 ]; then
    sudo cp -a /etc/pacman.conf "/etc/pacman.conf.bak-renan-$(date +%Y%m%d-%H%M%S)"
    PACMAN_BACKUP_DONE=1
  fi
}

add_pacman_option() {
  local key="$1" line="$2"
  if ! grep -qE "^[[:space:]]*${key}([[:space:]]|=|$)" /etc/pacman.conf; then
    backup_pacman_conf
    sudo sed -i "/^\[options\]/a ${line}" /etc/pacman.conf
    ok "pacman.conf: added '${line}'"
  fi
}

optimize_pacman_arch() {
  ok "Checking pacman optimizations (Color, ILoveCandy, ParallelDownloads)..."
  add_pacman_option "Color" "Color"
  add_pacman_option "ILoveCandy" "ILoveCandy"
  add_pacman_option "ParallelDownloads" "ParallelDownloads = 10"
}

ensure_xlibre_repo_arch() {
  if ! grep -q '^\[xlibre-beta\]' /etc/pacman.conf; then
    backup_pacman_conf
    ok "Adding the Xlibre repository (xlibre-beta) to /etc/pacman.conf..."
    printf '\n[xlibre-beta]\nServer = https://packages.xlibre.net/arch/beta/$arch\n' | sudo tee -a /etc/pacman.conf >/dev/null
    sudo pacman -Sy --noconfirm
  fi
}

configure_cinnamon_xorg() {
  ok "Configuring LightDM to start Cinnamon on Xorg..."
  sudo mkdir -p /etc/lightdm/lightdm.conf.d
  sudo tee /etc/lightdm/lightdm.conf.d/90-renan-cinnamon-xorg.conf >/dev/null <<'EOF'
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=cinnamon
EOF

  if [ -d "$TARGET_HOME" ] && [ ! -f "$TARGET_HOME/.dmrc" ]; then
    printf '[Desktop]\nSession=cinnamon\n' > "$TARGET_HOME/.dmrc"
    sudo chown "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.dmrc"
  fi

  if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    for dm in gdm gdm3 sddm xdm ly; do
      if systemctl is-active --quiet "$dm" 2>/dev/null; then
        warn "Display manager '$dm' is active. Disable it so LightDM can take over:"
        warn "  sudo systemctl disable --now $dm"
      fi
    done
    sudo systemctl enable lightdm.service >/dev/null 2>&1 \
      || warn "Could not enable lightdm.service automatically."
  fi
}

install_flatpak_sober() {
  if ! command -v flatpak >/dev/null 2>&1; then
    warn "flatpak not found; install it and run the script again."
    return 1
  fi

  ok "Adding Flathub remote (system)..."
  sudo flatpak remote-add --if-not-exists --system flathub https://flathub.org/repo/flathub.flatpakrepo

  if flatpak info --system org.vinegarhq.Sober >/dev/null 2>&1; then
    ok "Sober (Flatpak) is already installed."
  else
    ok "Installing Sober (org.vinegarhq.Sober) via Flatpak..."
    sudo flatpak install -y --noninteractive --system flathub org.vinegarhq.Sober
  fi
}

install_steam_flatpak_fallback() {
  warn "Trying to install Steam via Flatpak (com.valvesoftware.Steam)..."
  sudo flatpak remote-add --if-not-exists --system flathub https://flathub.org/repo/flathub.flatpakrepo
  sudo flatpak install -y --noninteractive --system flathub com.valvesoftware.Steam \
    || warn "Could not install Steam automatically. Install it with your distro's package manager."
}

install_arch() {
  optimize_pacman_arch
  ensure_xlibre_repo_arch

  # Xlibre is an Xorg fork and conflicts with xorg-server/xorg-server-common.
  if pacman -Qq | grep -qx 'xorg-server'; then
    warn "Removing old Xorg to install Xlibre (xlibre-xserver provides xorg-server)..."
    local remove_x=()
    if pacman -Qq | grep -qx 'xorg-server'; then
      remove_x+=(xorg-server)
    fi
    if pacman -Qq | grep -qx 'xorg-server-common'; then
      remove_x+=(xorg-server-common)
    fi
    if [ "${#remove_x[@]}" -gt 0 ]; then
      sudo pacman -Rdd --noconfirm "${remove_x[@]}" \
        || warn "Failed to remove old Xorg; remove it manually before installing xlibre-meta."
    fi
  fi

  local pkgs=(
    cinnamon
    lightdm
    lightdm-gtk-greeter
    xlibre-meta
    xorg-xinit
    xorg-xrandr
    xorg-xinput
    flatpak
    pacman-contrib
  )

  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    ok "Enabling the [multilib] repository in /etc/pacman.conf (backup created)..."
    backup_pacman_conf
    sudo awk '
      BEGIN { in_multi = 0 }
      /^#\[multilib\]$/ { print "[multilib]"; in_multi = 1; next }
      in_multi && /^#Include = \/etc\/pacman\.d\/mirrorlist$/ {
        print "Include = /etc/pacman.d/mirrorlist"
        in_multi = 0
        next
      }
      { print }
    ' /etc/pacman.conf > /tmp/pacman.conf.renan
    sudo install -m 0644 /tmp/pacman.conf.renan /etc/pacman.conf
    rm -f /tmp/pacman.conf.renan
    sudo pacman -Sy --noconfirm
  fi

  pkgs+=(steam)

  ok "Installing native Arch packages (Xlibre + Cinnamon Xorg + Steam + Flatpak): ${pkgs[*]}"
  sudo pacman -S --needed --noconfirm "${pkgs[@]}"

  # Automatic pacman package cache cleanup (keeps the last 3 versions).
  if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    sudo systemctl enable --now paccache.timer >/dev/null 2>&1 \
      || warn "Could not enable paccache.timer automatically."
  fi

  configure_cinnamon_xorg
  install_flatpak_sober || true
}

install_debian() {
  warn "Xlibre is configured automatically only on Arch; on Debian/Ubuntu the distro Xorg will be used."
  ok "Updating apt and installing Cinnamon (Xorg), LightDM, Flatpak..."
  sudo dpkg --add-architecture i386 || true
  sudo apt-get update
  sudo apt-get install -y \
    cinnamon lightdm lightdm-gtk-greeter \
    xorg xinit x11-xserver-utils \
    flatpak xdg-desktop-portal-gtk ca-certificates

  configure_cinnamon_xorg
  install_flatpak_sober || true

  if ! sudo apt-get install -y steam-installer 2>/dev/null; then
    if ! sudo apt-get install -y steam 2>/dev/null; then
      install_steam_flatpak_fallback || true
    fi
  fi
}

install_fedora() {
  warn "Xlibre is configured automatically only on Arch; on Fedora the distro Xorg will be used."
  ok "Installing Cinnamon (Xorg), LightDM, Flatpak (dnf)..."
  sudo dnf install -y \
    cinnamon lightdm lightdm-gtk-greeter \
    xorg-x11-server-Xorg xorg-x11-xinit xrandr \
    flatpak

  configure_cinnamon_xorg
  install_flatpak_sober || true

  if ! sudo dnf install -y steam 2>/dev/null; then
    warn "Steam not found in the repos (Fedora needs RPM Fusion nonfree)."
    install_steam_flatpak_fallback || true
  fi
}

case " ${DISTRO_ID} ${DISTRO_LIKE} " in
  *" arch "*) install_arch ;;
  *" debian "*|*" ubuntu "*) install_debian ;;
  *" fedora "*|*" rhel "*) install_fedora ;;
  *)
    die "Distro '${PRETTY}' is not supported by this script. Manually install Cinnamon + LightDM (Xorg), Steam and Flatpak + org.vinegarhq.Sober."
    ;;
esac

ok "Native layer complete."
cat <<EOF

Done:
  - Xlibre configured on Arch (xlibre-beta repository + xlibre-meta)
  - Cinnamon on Xorg configured as the LightDM session
    (/etc/lightdm/lightdm.conf.d/90-renan-cinnamon-xorg.conf)
  - Steam installed (or Flatpak fallback attempt logged above)
  - Flatpak + Flathub + Sober verified
  - pacman: Color/ILoveCandy/ParallelDownloads and paccache.timer (Arch)

Log out/in (or reboot) to enter Cinnamon through LightDM/Xlibre.
Video drivers (NVIDIA/Intel/etc.) remain the distro's responsibility.
EOF
