#!/usr/bin/env bash
# Camada nativa (fora do Nix): Cinnamon em Xorg + LightDM, Xlibre (Arch), Steam,
# Flatpak + Sober e otimizações de pacotes (pacman/paccache).
set -euo pipefail

TARGET_USER="${TARGET_USER:-$(id -un)}"
PACMAN_BACKUP_DONE=0

ok()   { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[aviso]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Rode como usuário normal (não como root). O script usa sudo."
command -v sudo >/dev/null 2>&1 || die "sudo não encontrado."
getent passwd "$TARGET_USER" >/dev/null 2>&1 || die "Usuário '$TARGET_USER' não existe."

# shellcheck disable=SC1091
. /etc/os-release
DISTRO_ID="${ID:-desconhecida}"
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
    ok "pacman.conf: adicionado '${line}'"
  fi
}

optimize_pacman_arch() {
  ok "Verificando otimizações do pacman (Color, ILoveCandy, ParallelDownloads)..."
  add_pacman_option "Color" "Color"
  add_pacman_option "ILoveCandy" "ILoveCandy"
  add_pacman_option "ParallelDownloads" "ParallelDownloads = 10"
}

ensure_xlibre_repo_arch() {
  if ! grep -q '^\[xlibre-beta\]' /etc/pacman.conf; then
    backup_pacman_conf
    ok "Adicionando repositório Xlibre (xlibre-beta) ao /etc/pacman.conf..."
    printf '\n[xlibre-beta]\nServer = https://packages.xlibre.net/arch/beta/$arch\n' | sudo tee -a /etc/pacman.conf >/dev/null
    sudo pacman -Sy --noconfirm
  fi
}

configure_cinnamon_xorg() {
  ok "Configurando LightDM para iniciar Cinnamon em Xorg..."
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
        warn "O display manager '$dm' está ativo. Desative-o para o LightDM assumir:"
        warn "  sudo systemctl disable --now $dm"
      fi
    done
    sudo systemctl enable lightdm.service >/dev/null 2>&1 \
      || warn "Não foi possível habilitar lightdm.service automaticamente."
  fi
}

install_flatpak_sober() {
  if ! command -v flatpak >/dev/null 2>&1; then
    warn "flatpak não encontrado; instale-o e rode o script novamente."
    return 1
  fi

  ok "Adicionando o remote Flathub (system)..."
  sudo flatpak remote-add --if-not-exists --system flathub https://flathub.org/repo/flathub.flatpakrepo

  if flatpak info --system org.vinegarhq.Sober >/dev/null 2>&1; then
    ok "Sober (Flatpak) já está instalado."
  else
    ok "Instalando Sober (org.vinegarhq.Sober) via Flatpak..."
    sudo flatpak install -y --noninteractive --system flathub org.vinegarhq.Sober
  fi
}

install_steam_flatpak_fallback() {
  warn "Tentando instalar o Steam via Flatpak (com.valvesoftware.Steam)..."
  sudo flatpak remote-add --if-not-exists --system flathub https://flathub.org/repo/flathub.flatpakrepo
  sudo flatpak install -y --noninteractive --system flathub com.valvesoftware.Steam \
    || warn "Não foi possível instalar o Steam automaticamente. Instale-o pelo gerenciador da sua distro."
}

install_arch() {
  optimize_pacman_arch
  ensure_xlibre_repo_arch

  # Xlibre é um fork do Xorg e conflita com xorg-server/xorg-server-common.
  if pacman -Qq | grep -qx 'xorg-server'; then
    warn "Removendo o Xorg antigo para instalar o Xlibre (xlibre-xserver fornece xorg-server)..."
    local remove_x=()
    if pacman -Qq | grep -qx 'xorg-server'; then
      remove_x+=(xorg-server)
    fi
    if pacman -Qq | grep -qx 'xorg-server-common'; then
      remove_x+=(xorg-server-common)
    fi
    if [ "${#remove_x[@]}" -gt 0 ]; then
      sudo pacman -Rdd --noconfirm "${remove_x[@]}" \
        || warn "Falha ao remover o Xorg antigo; remova manualmente antes de instalar xlibre-meta."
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
    ok "Habilitando o repositório [multilib] em /etc/pacman.conf (backup criado)..."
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

  ok "Instalando pacotes nativos no Arch (Xlibre + Cinnamon Xorg + Steam + Flatpak): ${pkgs[*]}"
  sudo pacman -S --needed --noconfirm "${pkgs[@]}"

  # Limpeza automática do cache de pacotes do pacman (mantém as 3 últimas versões).
  if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
    sudo systemctl enable --now paccache.timer >/dev/null 2>&1 \
      || warn "Não foi possível habilitar paccache.timer automaticamente."
  fi

  configure_cinnamon_xorg
  install_flatpak_sober || true
}

install_debian() {
  warn "Xlibre é configurado automaticamente apenas no Arch; no Debian/Ubuntu será usado o Xorg da distro."
  ok "Atualizando apt e instalando Cinnamon (Xorg), LightDM, Flatpak..."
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
  warn "Xlibre é configurado automaticamente apenas no Arch; no Fedora será usado o Xorg da distro."
  ok "Instalando Cinnamon (Xorg), LightDM, Flatpak (dnf)..."
  sudo dnf install -y \
    cinnamon lightdm lightdm-gtk-greeter \
    xorg-x11-server-Xorg xorg-x11-xinit xrandr \
    flatpak

  configure_cinnamon_xorg
  install_flatpak_sober || true

  if ! sudo dnf install -y steam 2>/dev/null; then
    warn "Steam não encontrado nos repos (Fedora precisa do RPM Fusion nonfree)."
    install_steam_flatpak_fallback || true
  fi
}

case " ${DISTRO_ID} ${DISTRO_LIKE} " in
  *" arch "*) install_arch ;;
  *" debian "*|*" ubuntu "*) install_debian ;;
  *" fedora "*|*" rhel "*) install_fedora ;;
  *)
    die "Distro '${PRETTY}' não suportada por este script. Instale manualmente Cinnamon + LightDM (Xorg), Steam e Flatpak + org.vinegarhq.Sober."
    ;;
esac

ok "Camada nativa concluída."
cat <<EOF

Feito:
  - Xlibre configurado no Arch (repositório xlibre-beta + xlibre-meta)
  - Cinnamon em Xorg configurado como sessão do LightDM
    (/etc/lightdm/lightdm.conf.d/90-renan-cinnamon-xorg.conf)
  - Steam instalado (ou tentativa via Flatpak registrada acima)
  - Flatpak + Flathub + Sober verificados
  - pacman: Color/ILoveCandy/ParallelDownloads e paccache.timer (Arch)

Faça logout/login (ou reinicie) para entrar no Cinnamon via LightDM/Xlibre.
Os drivers de vídeo (NVIDIA/Intel/etc.) continuam sendo responsabilidade da distro.
EOF
