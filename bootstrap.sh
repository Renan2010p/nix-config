#!/usr/bin/env bash
# Installs Nix (Arch via pacman; other distros via the official installer)
# and applies this repository's Home Manager configuration.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${TARGET_USER:-renan}"
HM_CONFIG="${HM_CONFIG:-renan}"
APPLY_ONLY=0

CACHE_KEY="cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
COMMUNITY_KEY="nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="

ok()   { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: ./bootstrap.sh [--apply-only]

  --apply-only   Do not install/configure Nix on the system; only apply Home Manager.

Optional variables:
  TARGET_USER=renan   User that owns the configuration (default: renan)
  HM_CONFIG=renan     Attribute in homeConfigurations (default: renan)
EOF
}

for arg in "$@"; do
  case "$arg" in
    --apply-only) APPLY_ONLY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $arg (use --help)" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "Run as a normal user ('$TARGET_USER'), not as root. The script uses sudo when needed."
[ "$(id -un)" = "$TARGET_USER" ] || die "This profile belongs to user '$TARGET_USER', but you are '$(id -un)'. Run as '$TARGET_USER' or adjust TARGET_USER/HM_CONFIG/home.nix."

if [ "$APPLY_ONLY" -eq 0 ]; then
  command -v sudo >/dev/null 2>&1 || die "sudo not found."

  ok "Requesting sudo password (needed to install/configure Nix)..."
  sudo -v

  # Keep the sudo timestamp alive while the script runs.
  ( while true; do sleep 50; sudo -n true 2>/dev/null || exit; kill -0 "$$" 2>/dev/null || exit; done ) &
  SUDO_KEEPALIVE_PID=$!
  trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

  # shellcheck disable=SC1091
  . /etc/os-release
  DISTRO_ID="${ID:-unknown}"
  DISTRO_LIKE="${ID_LIKE:-}"

  if [ "$DISTRO_ID" = "arch" ] || [[ " ${DISTRO_LIKE} " == *" arch "* ]]; then
    if [ ! -d /nix ] || ! command -v nix >/dev/null 2>&1; then
      ok "Arch Linux detected: installing Nix via pacman..."
      sudo pacman -S --needed --noconfirm nix
    else
      ok "Nix already installed via pacman; skipping installation."
    fi
  else
    case " ${DISTRO_ID} ${DISTRO_LIKE} " in
      *" debian "*|*" ubuntu "*)
        ok "Installing dependencies (apt)..."
        sudo apt-get update
        sudo apt-get install -y curl xz-utils tar git ca-certificates
        ;;
      *" fedora "*|*" rhel "*)
        ok "Installing dependencies (dnf)..."
        sudo dnf install -y curl xz tar git ca-certificates
        ;;
      *" suse "*|*" opensuse "*)
        ok "Installing dependencies (zypper)..."
        sudo zypper --non-interactive install curl xz tar git ca-certificates
        ;;
      *)
        warn "Unrecognized distro: make sure curl, xz, tar and git are installed."
        ;;
    esac

    if [ ! -d /nix ]; then
      ok "Installing Nix via the official installer (daemon mode)..."
      tmp_installer="$(mktemp)"
      curl -fsSL https://nixos.org/nix/install -o "$tmp_installer"
      bash "$tmp_installer" --daemon
      rm -f "$tmp_installer"
    else
      ok "Nix already installed (/nix exists); skipping installation."
    fi
  fi

  ok "Configuring /etc/nix/nix.conf (flakes, caches and optimizations)..."
  tmp_conf="$(mktemp)"
  if sudo test -f /etc/nix/nix.conf; then
    sudo cat /etc/nix/nix.conf > "$tmp_conf"
  fi

  # Remove an old block from this script, if any, and preserve the rest.
  awk '
    /^# >>> renan-nix >>>$/ { skip = 1; next }
    /^# <<< renan-nix <<<$/ { skip = 0; next }
    !skip { print }
  ' "$tmp_conf" > "$tmp_conf.clean"

  cat >> "$tmp_conf.clean" <<EOF

# >>> renan-nix >>>
experimental-features = nix-command flakes
trusted-users = root ${TARGET_USER}
auto-optimise-store = true
max-jobs = auto
cores = 0
sandbox = true
keep-outputs = true
keep-derivations = true
keep-going = true
warn-dirty = false
connect-timeout = 5
download-attempts = 3
http-connections = 25
fallback = true
# Automatically free space if the disk drops below 5 GiB free
min-free = 5368709120
max-free = 21474836480
substituters = https://cache.nixos.org https://nix-community.cachix.org
trusted-public-keys = ${CACHE_KEY} ${COMMUNITY_KEY}
# <<< renan-nix <<<
EOF

  sudo mkdir -p /etc/nix
  sudo install -m 0644 "$tmp_conf.clean" /etc/nix/nix.conf
  rm -f "$tmp_conf" "$tmp_conf.clean"

  if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    sudo systemctl daemon-reload || true

    if [ "$DISTRO_ID" = "arch" ] || [[ " ${DISTRO_LIKE} " == *" arch "* ]]; then
      sudo systemctl enable --now nix-daemon.socket >/dev/null 2>&1 \
        || sudo systemctl enable --now nix-daemon.service >/dev/null 2>&1 \
        || warn "Could not enable nix-daemon automatically."
    else
      sudo systemctl enable --now nix-daemon.service >/dev/null 2>&1 \
        || sudo systemctl enable --now nix-daemon.socket >/dev/null 2>&1 \
        || warn "Could not enable nix-daemon automatically."
    fi

    sudo systemctl try-restart nix-daemon.service >/dev/null 2>&1 || true

    for _ in $(seq 1 30); do
      [ -S /nix/var/nix/daemon-socket/socket ] && break
      sleep 0.5
    done
  else
    warn "systemd not detected; start nix-daemon manually if needed."
  fi
fi

# Load the Nix environment into this script session.
set +u
for f in /etc/profile.d/nix-daemon.sh /etc/profile.d/nix.sh /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh; do
  if [ -f "$f" ]; then
    # shellcheck disable=SC1090
    . "$f" || true
  fi
done
set -u
export PATH="/nix/var/nix/profiles/default/bin:$HOME/.nix-profile/bin:$PATH"

command -v nix >/dev/null 2>&1 \
  || die "Nix not found in PATH. Open a new terminal and run: ./bootstrap.sh --apply-only"

ok "Applying configuration with Home Manager..."
ok "On first run, packages are downloaded from the cache; this may take a few minutes."

cd "$REPO_DIR"
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch --flake "$REPO_DIR#$HM_CONFIG"
else
  nix --extra-experimental-features "nix-command flakes" \
    run "$REPO_DIR#home-manager" -- switch --flake "$REPO_DIR#$HM_CONFIG"
fi

ok "Done!"
cat <<EOF

Next steps:
  1. Reload your shell (or log out/in):  exec bash -l
  2. Test:  starship --version && btop --version && nix --version
  3. Native layer (Cinnamon Xorg, Steam, Flatpak + Sober):  ./system/essentials.sh
  4. To update later:  ./update.sh
  5. Old dotfiles were saved as *.hm-backup (e.g. ~/.bashrc.hm-backup)
EOF
