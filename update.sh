#!/usr/bin/env bash
# Updates nixpkgs/Home Manager and reapplies the configuration.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HM_CONFIG="${HM_CONFIG:-renan}"

ok()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

set +u
for f in /etc/profile.d/nix-daemon.sh /etc/profile.d/nix.sh /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh; do
  if [ -f "$f" ]; then
    # shellcheck disable=SC1090
    . "$f" || true
  fi
done
set -u
export PATH="/nix/var/nix/profiles/default/bin:$HOME/.nix-profile/bin:$HOME/.local/state/nix/profile/bin:$PATH"

command -v nix >/dev/null 2>&1 || die "Nix is not in PATH. Open a new terminal or run ./bootstrap.sh first."

cd "$REPO_DIR"

ok "Updating flake inputs (nixpkgs and Home Manager)..."
nix --extra-experimental-features "nix-command flakes" flake update

ok "Applying configuration..."
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch --flake "$REPO_DIR#$HM_CONFIG"
else
  nix --extra-experimental-features "nix-command flakes" \
    run "$REPO_DIR#home-manager" -- switch --flake "$REPO_DIR#$HM_CONFIG"
fi

ok "Updated successfully."
