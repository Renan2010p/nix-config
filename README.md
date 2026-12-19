# nix-config

**Modular, declarative and portable** Nix + Home Manager configuration for user `renan`.
Works on **Arch Linux** (installed via pacman) and on **other Linux distros** (installed via the official Nix installer), always with the same set of apps and settings.

It has two layers:

1. **User (Nix + Home Manager)** — declarative apps and dotfiles, identical on any distro.
2. **System (native script)** — things Nix should not manage: Cinnamon on Xorg + LightDM, Steam, Flatpak + Sober, Xlibre and drivers.

## What it configures

### Nix / Home Manager layer

- **Nix** with flakes enabled, caches (`cache.nixos.org` + `nix-community`), build optimizations (`max-jobs = auto`, `cores = 0`, `auto-optimise-store`, `keep-going`, `http-connections = 25`), weekly automatic garbage collection (keeps 30 days), monthly store deduplication (`nix-store --optimise` via timer) and emergency GC based on free space (`min-free` 5 GiB / `max-free` 20 GiB).
- **Shell**: Bash with larger history, aliases and `starship` (with Nerd Font), `zoxide`, `direnv` + `nix-direnv`, `fzf`, `bat`, `eza`, `btop`, `tmux`, `tealdeer`.
- **Git**: identity, `main` as default branch, `pull.rebase`, `push.autoSetupRemote`, `rerere`, `git-lfs` and diffs with `delta`.
- **Default session**: `~/.dmrc` with `Session=cinnamon` (Cinnamon on Xorg).
- **Packages** split into modules that can be enabled/disabled individually:
  - `cli`: terminal utilities, networking, files and monitoring.
  - `dev`: Python/uv, Node/pnpm, Go, C/C++, cmake/meson/ninja, gdb, lld, just, gh, **Godot 4.8-stable** (`godot_4_8`, latest stable release).
  - `desktop`: **Firefox Nightly** (`firefox-nightly-bin`), **Brave Origin Nightly** (`brave-origin-nightly-bin`), Discord, essential GNOME apps, Nerd Font JetBrains Mono and fontconfig.
  - `media`: ffmpeg, mpv, vlc, yt-dlp, ImageMagick.
  - `ai`: opencode and llama.cpp.
  - `gaming`: PrismLauncher, Moonlight and MangoHud.
- **Dotfiles**: Home Manager only manages declared files. Any existing file it replaces is saved as `*.hm-backup`.

#### Browsers

- **Firefox Nightly**: comes from the `nix-community/flake-firefox-nightly` flake (updated together with `./update.sh`).
- **Brave Origin Nightly**: packaged in `pkgs/brave-origin-nightly.nix` from Brave's official `.deb`, version `1.103.31` (same artifact as AUR `brave-origin-nightly-bin`). To update, change `version`, `url` and `hash` in that file.

### Native layer (`system/essentials.sh`)

- **Xlibre** on Arch (Xorg fork): adds the `xlibre-beta` repository (`packages.xlibre.net/arch/beta`) and installs `xlibre-meta` instead of `xorg-server`/`xorg-server-common`.
- **Cinnamon on Xorg** with **LightDM** (`user-session=cinnamon`, `lightdm-gtk-greeter` greeter).
- **Steam** natively (enables `[multilib]` on Arch if needed; on Debian/Fedora tries the native package and falls back to Flatpak if unavailable).
- **Flatpak** + **Flathub** remote + **Sober** app (`org.vinegarhq.Sober`).
- **Arch package optimizations**: ensures `Color`, `ILoveCandy` and `ParallelDownloads = 10` in `pacman.conf` (with backup) and installs `pacman-contrib` with `paccache.timer` to clean the package cache automatically (keeps the last 3 versions).

> Video drivers (NVIDIA/Intel), kernel and similar items are still installed by the distro.
> Nix does not touch Xorg, LightDM, Steam or Flatpak to avoid breaking system integration.

## Structure

```text
nix-config/
├── flake.nix                    # inputs: nixpkgs + home-manager + flake-firefox-nightly
├── flake.lock                   # pinned versions (commit to Git)
├── home.nix                     # user, stateVersion, imports, environment variables
├── bootstrap.sh                 # installs Nix (Arch/others) and applies Home Manager
├── update.sh                    # nix flake update + home-manager switch
├── pkgs/
│   └── brave-origin-nightly.nix # Brave Origin Nightly from the official .deb
├── system/
│   └── essentials.sh            # Cinnamon Xorg + LightDM, Xlibre, Steam, Flatpak + Sober (native)
├── modules/
│   ├── options.nix              # my.*.enable options (enable/disable categories)
│   ├── nix.nix                  # Nix/Home Manager settings, cache, GC, genericLinux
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

## Installation

Requirements: Linux `x86_64`, systemd, internet and ~5 GB free for the Nix store.

### 1. Nix + Home Manager

```bash
cd ~/nix-config
./bootstrap.sh
```

The script:

1. Asks for your `sudo` password (the agent/AI cannot type your password).
2. On Arch: installs the `nix` package via `pacman` and enables `nix-daemon.socket`.
   On other distros: installs basic dependencies and runs the official Nix installer (`--daemon`).
3. Writes a managed block in `/etc/nix/nix.conf` with flakes, caches, `auto-optimise-store`, `max-jobs = auto`, `cores = 0`, `keep-going`, disk-based GC (`min-free`/`max-free`) and `trusted-users`.
4. Applies the configuration with `home-manager switch --flake .#renan`.

After it finishes, reload your shell:

```bash
exec bash -l
```

### 2. Native system layer

```bash
cd ~/nix-config
./system/essentials.sh
```

This configures Xlibre + Cinnamon on Xorg/LightDM, installs Steam and ensures Flatpak + Flathub + Sober.
Log out/in (or reboot) to enter Cinnamon through LightDM.

> If Nix is already installed and you only want to reapply the configuration:
> `./bootstrap.sh --apply-only`

## Daily usage

Edit the modules and apply:

```bash
cd ~/nix-config
home-manager switch --flake .#renan
```

Update nixpkgs, Home Manager, Firefox Nightly and reapply:

```bash
./update.sh
```

> If the directory is a Git repository and you create new files, run `git add` on them before `home-manager switch` (Nix only sees tracked files in Git).

Manual garbage collection:

```bash
nix-collect-garbage --delete-older-than 30d
```

Rollback (Home Manager generations):

```bash
home-manager generations
/nix/store/<...>-home-manager-generation/activate
```

## Customization

### Disable categories

In `home.nix`, uncomment and adjust:

```nix
my = {
  gaming.enable = false;   # example: do not install PrismLauncher/Moonlight/MangoHud
  desktop.enable = true;
  # ...
};
```

### Add packages

Add them to `modules/packages/cli.nix` (or the category module) inside `home.packages`:

```nix
home.packages = with pkgs; [
  # ...
  htop
  neofetch
];
```

### Use another user

If using it on another machine with a different username, adjust:

1. `flake.nix`: `homeConfigurations.<user>` (and `#renan` in the commands/scripts).
2. `home.nix`: `home.username` and `home.homeDirectory`.
3. `bootstrap.sh` / `update.sh`: `HM_CONFIG` and `TARGET_USER` (default `renan`).

## Notes

- **Xlibre**: configured automatically on Arch (`xlibre-beta` repository, `xlibre-meta` package). On Debian/Fedora the script uses the distro Xorg, since Xlibre is not in their official repositories; install it manually there if you want it too.
- **Cinnamon on Xorg**: LightDM uses the `cinnamon.desktop` session (Xorg). The script does not restart LightDM to avoid dropping your session; log out/reboot after running it.
- **Godot**: `godot_4_8` is the latest stable release (4.8-stable, Dec 2026); Nix pulls it from the nixpkgs cache.
- **Steam**: on Arch it needs the `[multilib]` repository (the script enables it if missing, with a `pacman.conf` backup). 32-bit drivers (NVIDIA/Intel) remain the distro's responsibility.
- **NVIDIA / NixGL**: on systems with proprietary NVIDIA, Nix GUI apps may need `nixGL` to use the dedicated GPU. By default they use Mesa/Intel or software rendering; system configuration (Xorg/Wayland/drivers) remains the distro's responsibility.
- **First activation**: downloads packages from the Nix cache (may take a few minutes). Subsequent activations are fast.
- **Sandbox**: `sandbox = true` is the safe default. If some distro reports a sandbox error, change it to `sandbox = false` in `/etc/nix/nix.conf` and restart `nix-daemon.service`.
- **Home Manager master + nixpkgs unstable**: `home.enableNixpkgsReleaseCheck = false` avoids version warnings.

## Publish to GitHub

```bash
cd ~/nix-config
git init -b main
git add .
git commit -m "Modular, portable Nix + Home Manager configuration"
# Create an empty repository on GitHub, then:
git remote add origin git@github.com:Renan2010p/nix-config.git
git push -u origin main
```

> `flake.lock` must be committed. On any other machine:
> `git clone git@github.com:Renan2010p/nix-config.git ~/nix-config && cd ~/nix-config && ./bootstrap.sh && ./system/essentials.sh`
