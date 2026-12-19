#!/usr/bin/env bash
# Atualiza nixpkgs/Home Manager e reaplica a configuração.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HM_CONFIG="${HM_CONFIG:-renan}"

ok()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

set +u
for f in /etc/profile.d/nix-daemon.sh /etc/profile.d/nix.sh /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh; do
  if [ -f "$f" ]; then
    # shellcheck disable=SC1090
    . "$f" || true
  fi
done
set -u
export PATH="/nix/var/nix/profiles/default/bin:$HOME/.nix-profile/bin:$HOME/.local/state/nix/profile/bin:$PATH"

command -v nix >/dev/null 2>&1 || die "Nix não está no PATH. Abra um terminal novo ou rode ./bootstrap.sh primeiro."

cd "$REPO_DIR"

ok "Atualizando inputs do flake (nixpkgs e Home Manager)..."
nix --extra-experimental-features "nix-command flakes" flake update

ok "Aplicando a configuração..."
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch --flake "$REPO_DIR#$HM_CONFIG"
else
  nix --extra-experimental-features "nix-command flakes" \
    run "$REPO_DIR#home-manager" -- switch --flake "$REPO_DIR#$HM_CONFIG"
fi

ok "Atualizado com sucesso."
