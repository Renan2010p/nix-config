#!/usr/bin/env bash
# Camada nativa (fora do Nix): Cinnamon em Xorg + LightDM, Steam, Flatpak + Sober.
# Testado no Arch Linux; inclui caminhos para Debian/Ubuntu e Fedora.
set -euo pipefail

TARGET_USER="${TARGET_USER:-$(id -un)}"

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
  local pkgs=(
    cinnamon
    lightdm
    lightdm-gtk-greeter
    xorg-xinit
    xorg-xrandr
    xorg-xinput
    flatpak
  )

  if ! pacman -Qq xlibre-xserver >/dev/null 2>&1 && ! pacman -Qq xorg-server >/dev/null 2>&1; then
    pkgs+=(xorg-server)
  fi

  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    ok "Habilitando o repositório [multilib] em /etc/pacman.conf (backup criado)..."
    sudo cp -a /etc/pacman.conf "/etc/pacman.conf.bak-renan-$(date +%Y%m%d-%H%M%S)"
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

  ok "Instalando pacotes nativos no Arch: ${pkgs[*]}"
  sudo pacman -S --needed --noconfirm "${pkgs[@]}"

  configure_cinnamon_xorg
  install_flatpak_sober || true
}

install_debian() {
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
  - Cinnamon em Xorg configurado como sessão do LightDM
    (/etc/lightdm/lightdm.conf.d/90-renan-cinnamon-xorg.conf)
  - Steam instalado (ou tentativa via Flatpak registrada acima)
  - Flatpak + Flathub + Sober verificados

Faça logout/login (ou reinicie) para entrar no Cinnamon via LightDM.
Os drivers de vídeo (NVIDIA/Intel/etc.) continuam sendo responsabilidade da distro.
EOF
