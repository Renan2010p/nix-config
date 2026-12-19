# nix-config

Configuração **modular, declarativa e portátil** do Nix + Home Manager para o usuário `renan`.
Funciona em **Arch Linux** (instalação via pacman) e em **outras distros Linux** (instalação pelo instalador oficial do Nix), sempre com o mesmo conjunto de apps e configurações.

Ela tem duas camadas:

1. **Usuário (Nix + Home Manager)** — apps e dotfiles declarativos, iguais em qualquer distro.
2. **Sistema (script nativo)** — o que não deve ser gerenciado pelo Nix: Cinnamon em Xorg + LightDM, Steam, Flatpak + Sober e drivers.

## O que ele configura

### Camada Nix / Home Manager

- **Nix** com flakes habilitados, caches (`cache.nixos.org` + `nix-community`), otimizações de build (`max-jobs = auto`, `cores = 0`, `auto-optimise-store`, `keep-going`, `http-connections = 25`), coleta de lixo automática semanal (mantém 30 dias), deduplicação mensal do store (`nix-store --optimise` via timer) e GC emergencial por espaço livre (`min-free` 5 GiB / `max-free` 20 GiB).
- **Shell**: Bash com histórico maior, aliases e `starship` (com Nerd Font), `zoxide`, `direnv` + `nix-direnv`, `fzf`, `bat`, `eza`, `btop`, `tmux`, `tealdeer`.
- **Git**: identidade, `main` como branch padrão, `pull.rebase`, `push.autoSetupRemote`, `rerere`, `git-lfs` e diffs com `delta`.
- **Sessão padrão**: `~/.dmrc` com `Session=cinnamon` (Cinnamon no Xorg).
- **Pacotes** divididos em módulos que podem ser ligados/desligados individualmente:
  - `cli`: utilitários de terminal, rede, arquivos e monitoramento.
  - `dev`: Python/uv, Node/pnpm, Go, C/C++, cmake/meson/ninja, gdb, lld, just, gh, **Godot 4.8-stable** (`godot_4_8`, versão estável mais recente).
  - `desktop`: **Firefox Nightly** (`firefox-nightly-bin`), **Brave Origin Nightly** (`brave-origin-nightly-bin`), Discord, apps GNOME essenciais, Nerd Font JetBrains Mono e fontconfig.
  - `media`: ffmpeg, mpv, vlc, yt-dlp, ImageMagick.
  - `ai`: opencode e llama.cpp.
  - `gaming`: PrismLauncher, Moonlight e MangoHud.
- **Dotfiles**: o Home Manager gerencia apenas os arquivos declarados. Qualquer arquivo existente que for substituído é salvo como `*.hm-backup`.

#### Navegadores

- **Firefox Nightly**: vem do flake `nix-community/flake-firefox-nightly` (atualizado junto com `./update.sh`).
- **Brave Origin Nightly**: empacotado em `pkgs/brave-origin-nightly.nix` a partir do `.deb` oficial da Brave, na versão `1.103.31` (mesmo artefato do AUR `brave-origin-nightly-bin`). Para atualizar, mude `version`, `url` e `hash` no arquivo.

### Camada nativa (`system/essenciais.sh`)

- **Xlibre** no Arch (fork do Xorg): adiciona o repositório `xlibre-beta` (`packages.xlibre.net/arch/beta`) e instala `xlibre-meta` no lugar do `xorg-server`/`xorg-server-common`.
- **Cinnamon em Xorg** com **LightDM** (`user-session=cinnamon`, greeter `lightdm-gtk-greeter`).
- **Steam** nativo (habilita `[multilib]` no Arch se precisar; em Debian/Fedora tenta o pacote nativo e cai para Flatpak se não existir).
- **Flatpak** + remote **Flathub** + app **Sober** (`org.vinegarhq.Sober`).
- **Otimizações de pacotes no Arch**: garante `Color`, `ILoveCandy` e `ParallelDownloads = 10` no `pacman.conf` (com backup) e instala `pacman-contrib` com `paccache.timer` para limpar o cache de pacotes automaticamente (mantém as 3 últimas versões).

> Drivers de vídeo (NVIDIA/Intel), kernel e afins continuam sendo instalados pela distro.
> O Nix não mexe em Xorg, LightDM, Steam ou Flatpak para não quebrar a integração do sistema.

## Estrutura

```text
nix-config/
├── flake.nix                    # inputs: nixpkgs + home-manager + flake-firefox-nightly
├── flake.lock                   # versões travadas (commit no Git)
├── home.nix                     # usuário, stateVersion, imports, variáveis de ambiente
├── bootstrap.sh                 # instala o Nix (Arch/outras) e aplica o Home Manager
├── update.sh                    # nix flake update + home-manager switch
├── pkgs/
│   └── brave-origin-nightly.nix # Brave Origin Nightly a partir do .deb oficial
├── system/
│   └── essenciais.sh            # Cinnamon Xorg + LightDM, Steam, Flatpak + Sober (nativo)
├── modules/
│   ├── options.nix              # opções my.*.enable (liga/desliga categorias)
│   ├── nix.nix                  # ajustes Nix/Home Manager, cache, GC, genericLinux
│   ├── shell.nix                # Bash, Starship, Zoxide, Direnv, Fzf, Bat, Eza, Btop, Tmux, Tealdeer
│   ├── git.nix                  # Git + Delta
│   └── packages/
│       ├── cli.nix
│       ├── dev.nix
│       ├── desktop.nix
│       ├── media.nix
│       ├── ai.nix
│       └── gaming.nix
└── README.md
```

## Instalação

Requisitos: Linux `x86_64`, systemd, internet e ~5 GB livres para o store do Nix.

### 1. Nix + Home Manager

```bash
cd ~/nix-config
./bootstrap.sh
```

O script:

1. Pede a senha do `sudo` (o agente/IA não consegue digitar sua senha).
2. No Arch: instala o pacote `nix` via `pacman` e habilita `nix-daemon.socket`.
   Nas outras distros: instala dependências básicas e roda o instalador oficial do Nix (`--daemon`).
3. Escreve um bloco gerenciado em `/etc/nix/nix.conf` com flakes, caches, `auto-optimise-store`, `max-jobs = auto`, `cores = 0` e `trusted-users`.
4. Aplica a configuração com `home-manager switch --flake .#renan`.

Depois de terminar, recarregue o shell:

```bash
exec bash -l
```

### 2. Camada nativa do sistema

```bash
cd ~/nix-config
./system/essenciais.sh
```

Isso configura Cinnamon no Xorg/LightDM, instala Steam e garante Flatpak + Flathub + Sober.
Faça logout/login (ou reinicie) para entrar no Cinnamon pelo LightDM.

> Se o Nix já estiver instalado e você só quer reaplicar a configuração:
> `./bootstrap.sh --apply-only`

## Uso diário

Edite os módulos e aplique:

```bash
cd ~/nix-config
home-manager switch --flake .#renan
```

Atualizar nixpkgs, Home Manager, Firefox Nightly e reaplicar:

```bash
./update.sh
```

> Se o diretório for um repositório Git e você criar arquivos novos, rode `git add` neles antes do `home-manager switch` (o Nix só enxerga arquivos rastreados no Git).

Coleta de lixo manual:

```bash
nix-collect-garbage --delete-older-than 30d
```

Rollback (gerações do Home Manager):

```bash
home-manager generations
/nix/store/<...>-home-manager-generation/activate
```

## Personalização

### Desligar categorias

Em `home.nix`, descomente e ajuste:

```nix
my = {
  gaming.enable = false;   # exemplo: não instalar PrismLauncher/Moonlight/MangoHud
  desktop.enable = true;
  # ...
};
```

### Adicionar pacotes

Coloque em `modules/packages/cli.nix` (ou no módulo da categoria) dentro de `home.packages`:

```nix
home.packages = with pkgs; [
  # ...
  htop
  neofetch
];
```

### Usar outro usuário

Se for usar em outra máquina com outro nome de usuário, ajuste:

1. `flake.nix`: `homeConfigurations.<usuario>` (e o `#renan` nos comandos/scripts).
2. `home.nix`: `home.username` e `home.homeDirectory`.
3. `bootstrap.sh` / `update.sh`: `HM_CONFIG` e `TARGET_USER` (padrão `renan`).

## Observações

- **Xlibre**: configurado automaticamente no Arch (repositório `xlibre-beta`, pacote `xlibre-meta`). Em Debian/Fedora o script usa o Xorg da distro, pois o Xlibre não está nos repositórios oficiais dessas distros; instale-o manualmente por fora se quiser lá também.
- **Cinnamon em Xorg**: o LightDM usa a sessão `cinnamon.desktop` (Xorg). O script não reinicia o LightDM para não derrubar sua sessão; faça logout/reboot depois de rodar.
- **Godot**: `godot_4_8` é a versão estável mais recente (4.8-stable, dez/2026); o Nix pega do cache do nixpkgs.
- **Steam**: no Arch precisa do repositório `[multilib]` (o script habilita se faltar, com backup do `pacman.conf`). Drivers 32-bit (NVIDIA/Intel) continuam por conta da distro.
- **NVIDIA / NixGL**: em sistemas com NVIDIA proprietária, apps GUI do Nix podem precisar de `nixGL` para usar a GPU dedicada. Por padrão eles usam Mesa/Intel ou software; a configuração do sistema (Xorg/Wayland/drivers) continua sendo a da distro.
- **Primeira ativação**: baixa os pacotes do cache do Nix (pode levar alguns minutos). Ativações seguintes são rápidas.
- **Sandbox**: `sandbox = true` é o padrão seguro. Se em alguma distro aparecer erro de sandbox, troque para `sandbox = false` em `/etc/nix/nix.conf` e reinicie `nix-daemon.service`.
- **Home Manager master + nixpkgs unstable**: `home.enableNixpkgsReleaseCheck = false` evita avisos de versão.

## Publicar no GitHub

```bash
cd ~/nix-config
git init -b main
git add .
git commit -m "Configuração Nix + Home Manager modular e portátil"
# Crie o repositório vazio no GitHub e depois:
git remote add origin git@github.com:Renan-Lucas-PROJECTS/nix-config.git
git push -u origin main
```

> O `flake.lock` deve ser commitado. Depois, em qualquer máquina:
> `git clone <repo> ~/nix-config && cd ~/nix-config && ./bootstrap.sh && ./system/essenciais.sh`
