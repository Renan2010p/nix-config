#!/usr/bin/env bash
# Instala o Nix (Arch via pacman; outras distros via instalador oficial)
# e aplica a configuração do Home Manager deste repositório.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${TARGET_USER:-renan}"
HM_CONFIG="${HM_CONFIG:-renan}"
APPLY_ONLY=0

CACHE_KEY="cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
COMMUNITY_KEY="nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="

ok()   { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[aviso]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Uso: ./bootstrap.sh [--apply-only]

  --apply-only   Não instala/configure o Nix no sistema; só aplica o Home Manager.

Variáveis opcionais:
  TARGET_USER=renan   Usuário dono da configuração (padrão: renan)
  HM_CONFIG=renan     Atributo em homeConfigurations (padrão: renan)
EOF
}

for arg in "$@"; do
  case "$arg" in
    --apply-only) APPLY_ONLY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Opção desconhecida: $arg (use --help)" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "Rode como usuário normal ('$TARGET_USER'), não como root. O script usa sudo quando precisa."
[ "$(id -un)" = "$TARGET_USER" ] || die "Este perfil pertence ao usuário '$TARGET_USER', mas você está como '$(id -un)'. Rode como '$TARGET_USER' ou ajuste TARGET_USER/HM_CONFIG/home.nix."

if [ "$APPLY_ONLY" -eq 0 ]; then
  command -v sudo >/dev/null 2>&1 || die "sudo não encontrado."

  ok "Pedindo senha do sudo (necessária para instalar/configurar o Nix)..."
  sudo -v

  # Mantém o timestamp do sudo ativo enquanto o script roda.
  ( while true; do sleep 50; sudo -n true 2>/dev/null || exit; kill -0 "$$" 2>/dev/null || exit; done ) &
  SUDO_KEEPALIVE_PID=$!
  trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

  # shellcheck disable=SC1091
  . /etc/os-release
  DISTRO_ID="${ID:-desconhecida}"
  DISTRO_LIKE="${ID_LIKE:-}"

  if [ "$DISTRO_ID" = "arch" ] || [[ " ${DISTRO_LIKE} " == *" arch "* ]]; then
    if [ ! -d /nix ] || ! command -v nix >/dev/null 2>&1; then
      ok "Arch Linux detectado: instalando Nix via pacman..."
      sudo pacman -S --needed --noconfirm nix
    else
      ok "Nix já instalado via pacman; pulando instalação."
    fi
  else
    case " ${DISTRO_ID} ${DISTRO_LIKE} " in
      *" debian "*|*" ubuntu "*)
        ok "Instalando dependências (apt)..."
        sudo apt-get update
        sudo apt-get install -y curl xz-utils tar git ca-certificates
        ;;
      *" fedora "*|*" rhel "*)
        ok "Instalando dependências (dnf)..."
        sudo dnf install -y curl xz tar git ca-certificates
        ;;
      *" suse "*|*" opensuse "*)
        ok "Instalando dependências (zypper)..."
        sudo zypper --non-interactive install curl xz tar git ca-certificates
        ;;
      *)
        warn "Distro não reconhecida: garanta curl, xz, tar e git instalados."
        ;;
    esac

    if [ ! -d /nix ]; then
      ok "Instalando Nix pelo instalador oficial (modo daemon)..."
      tmp_installer="$(mktemp)"
      curl -fsSL https://nixos.org/nix/install -o "$tmp_installer"
      bash "$tmp_installer" --daemon
      rm -f "$tmp_installer"
    else
      ok "Nix já instalado (/nix existe); pulando instalação."
    fi
  fi

  ok "Configurando /etc/nix/nix.conf (flakes, caches e otimizações)..."
  tmp_conf="$(mktemp)"
  if sudo test -f /etc/nix/nix.conf; then
    sudo cat /etc/nix/nix.conf > "$tmp_conf"
  fi

  # Remove um bloco antigo deste script, se existir, e preserva o resto.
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
# Libera espaço automaticamente se o disco ficar com menos de 5 GiB livres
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
        || warn "Não foi possível habilitar o nix-daemon automaticamente."
    else
      sudo systemctl enable --now nix-daemon.service >/dev/null 2>&1 \
        || sudo systemctl enable --now nix-daemon.socket >/dev/null 2>&1 \
        || warn "Não foi possível habilitar o nix-daemon automaticamente."
    fi

    sudo systemctl try-restart nix-daemon.service >/dev/null 2>&1 || true

    for _ in $(seq 1 30); do
      [ -S /nix/var/nix/daemon-socket/socket ] && break
      sleep 0.5
    done
  else
    warn "systemd não detectado; inicie o nix-daemon manualmente se necessário."
  fi
fi

# Carrega o ambiente do Nix nesta sessão do script.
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
  || die "Nix não encontrado no PATH. Abra um terminal novo e rode: ./bootstrap.sh --apply-only"

ok "Aplicando a configuração com Home Manager..."
ok "Na primeira vez os pacotes são baixados do cache; pode levar alguns minutos."

cd "$REPO_DIR"
if command -v home-manager >/dev/null 2>&1; then
  home-manager switch --flake "$REPO_DIR#$HM_CONFIG"
else
  nix --extra-experimental-features "nix-command flakes" \
    run "$REPO_DIR#home-manager" -- switch --flake "$REPO_DIR#$HM_CONFIG"
fi

ok "Pronto!"
cat <<EOF

Próximos passos:
  1. Recarregue o shell (ou faça logout/login):  exec bash -l
  2. Teste:  starship --version && btop --version && nix --version
  3. Camada nativa (Cinnamon Xorg, Steam, Flatpak + Sober):  ./system/essenciais.sh
  4. Para atualizar depois:  ./update.sh
  5. Dotfiles antigos foram salvos como *.hm-backup (ex.: ~/.bashrc.hm-backup)
EOF
