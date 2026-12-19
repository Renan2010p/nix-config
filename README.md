# nix-config

Configuração **modular, declarativa e portátil** do Nix + Home Manager para o usuário `renan`.
Funciona em **Arch Linux** (instalação via pacman) e em **outras distros Linux** (instalação pelo instalador oficial do Nix), sempre com o mesmo conjunto de apps e configurações.

## O que ele configura

- **Nix** com flakes habilitados, caches (`cache.nixos.org` + `nix-community`), otimizações de build (`max-jobs = auto`, `cores = 0`, `auto-optimise-store`) e coleta de lixo automática semanal (mantém 30 dias).
- **Shell**: Bash com histórico maior, aliases e `starship` (com Nerd Font), `zoxide`, `direnv` + `nix-direnv`, `fzf`, `bat`, `eza`, `btop`, `tmux`, `tealdeer`.
- **Git**: identidade, `main` como branch padrão, `pull.rebase`, `push.autoSetupRemote`, `rerere`, `git-lfs` e diffs com `delta`.
- **Pacotes** divididos em módulos que podem ser ligados/desligados individualmente:
  - `cli`: utilitários de terminal, rede, arquivos e monitoramento.
  - `dev`: Python/uv, Node/pnpm, Go, C/C++, cmake/meson/ninja, gdb, lld, just, gh, Godot.
  - `desktop`: Firefox, Brave, Discord, apps GNOME essenciais, Nerd Font JetBrains Mono e fontconfig.
  - `media`: ffmpeg, mpv, vlc, yt-dlp, ImageMagick.
  - `ai`: opencode e llama.cpp.
  - `gaming`: PrismLauncher, Moonlight e MangoHud.
- **Dotfiles**: o Home Manager gerencia apenas os arquivos declarados. Qualquer arquivo existente que for substituído é salvo como `*.hm-backup`.

### O que NÃO é gerenciado pelo Nix

Coisas que dependem do sistema/drivers continuam sendo instaladas pela distro (para não quebrar integração):
kernel, drivers NVIDIA/Intel, `steam`, `wine`, `sunshine`, `gamemode`, `flatpak` e apps Flatpak.
Em qualquer distro nova, instale esses itens pelo gerenciador nativo se precisar.

## Estrutura

```text
nix-config/
├── flake.nix                    # inputs: nixpkgs + home-manager; saída homeConfigurations.renan
├── flake.lock                   # versões travadas (commit no Git)
├── home.nix                     # usuário, stateVersion, imports, variáveis de ambiente
├── bootstrap.sh                 # instala o Nix (Arch/outras) e aplica o Home Manager
├── update.sh                    # nix flake update + home-manager switch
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

> Se o Nix já estiver instalado e você só quer reaplicar a configuração:
> `./bootstrap.sh --apply-only`

## Uso diário

Edite os módulos e aplique:

```bash
cd ~/nix-config
home-manager switch --flake .#renan
```

Atualizar nixpkgs e Home Manager e reaplicar:

```bash
./update.sh
```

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
> `git clone <repo> ~/nix-config && cd ~/nix-config && ./bootstrap.sh`
