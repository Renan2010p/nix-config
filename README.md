# nix-config

**Modular, declarative and portable** Nix + Home Manager configuration for user `renan`.
Works on **Arch Linux** (installed via pacman) and on **other Linux distros** (installed via the official Nix installer), always with the same set of apps and settings.

It is **Nix-first**: user apps, dotfiles, Steam, Flatpak + Sober, browsers, Godot, etc. are all declared in Nix/Home Manager. The native script only touches host-level pieces that standalone Home Manager cannot manage on Arch (Xlibre, Cinnamon/LightDM, pacman settings).

## What it configures

### Nix / Home Manager layer

- **Nix** with flakes enabled, caches (`cache.nixos.org` + `nix-community`), build optimizations (`max-jobs = auto`, `cores = 0`, `auto-optimise-store`, `keep-going`, `http-connections = 25`), weekly automatic garbage collection (keeps 30 days), monthly store deduplication (`nix-store --optimise` via timer) and emergency GC based on free space (`min-free` 5 GiB / `max-free` 20 GiB).
- **Shell**: Bash with larger history, aliases and `starship` (with Nerd Font), `zoxide`, `direnv` + `nix-direnv`, `fzf`, `bat`, `eza`, `btop`, `tmux`, `tealdeer`.
- **Git**: identity, `main` as default branch, `pull.rebase`, `push.autoSetupRemote`, `rerere`, `git-lfs` and diffs with `delta`.
- **Default session**: `~/.dmrc` with `Session=cinnamon` (Cinnamon on Xorg).
- **Flatpak (pure Nix)** via `nix-flatpak` Home Manager module:
  - Flathub remote declared in Nix;
  - **Sober** (`org.vinegarhq.Sober`) declared in Nix and installed in the user Flatpak installation;
  - weekly automatic Flatpak updates through a systemd user timer;
  - `flatpak` CLI itself also comes from Nix.
- **Packages** split into modules that can be enabled/disabled individually:
  - `cli`: terminal utilities, networking, files and monitoring.
  - `dev`: Python/uv, Node/pnpm, Go, C/C++, cmake/meson/ninja, gdb, lld, just, gh, **Godot 4.8-stable** (`godot_4_8`, latest stable release).
  - `desktop`: **Firefox Nightly** (`firefox-nightly-bin`), **Brave Origin Nightly** (`brave-origin-nightly-bin`), Discord, essential GNOME apps, Nerd Font JetBrains Mono and fontconfig.
  - `media`: ffmpeg, mpv, vlc, yt-dlp, ImageMagick.
  - `ai`: opencode and llama.cpp.
  - `gaming`: **Steam** (`pkgs.steam` with host graphics-driver paths enabled for non-NixOS distros), PrismLauncher, Moonlight and MangoHud.
- **Dotfiles**: Home Manager only manages declared files. Any existing file it replaces is saved as `*.hm-backup`.

#### Browsers

- **Firefox Nightly**: comes from the `nix-community/flake-firefox-nightly` flake (updated together with `./update.sh`).
- **Brave Origin Nightly**: packaged in `pkgs/brave-origin-nightly.nix` from Brave's official `.deb`, version `1.103.31` (same artifact as AUR `brave-origin-nightly-bin`). To update, change `version`, `url` and `hash` in that file.

### Host layer (`system/essentials.sh`) — Arch-centric

Home Manager standalone cannot manage display managers or system X servers on Arch, so this small script handles only:

- **Xlibre** on Arch (Xorg fork): adds the `xlibre-beta` repository (`packages.xlibre.net/arch/beta`) and installs `xlibre-meta` instead of `xorg-server`/`xorg-server-common`.
- **Cinnamon on Xorg** with **LightDM** (`user-session=cinnamon`, `lightdm-gtk-greeter` greeter).
- **Arch package-cache optimizations**: ensures `Color`, `ILoveCandy` and `ParallelDownloads = 10` in `pacman.conf` (with backup) and installs `pacman-contrib` with `paccache.timer` to clean the package cache automatically (keeps the last 3 versions).

> Video drivers (NVIDIA/Intel), kernel and similar items are still installed by the distro.
> On Debian/Fedora the script falls back to the distro Xorg (Xlibre is automatic only on Arch).

## Structure

```text
nix-config/
├── flake.nix                    # inputs: nixpkgs, home-manager, firefox-nightly, nix-flatpak
├── flake.lock                   # pinned versions (commit to Git)
├── home.nix                     # user, stateVersion, imports, environment variables
├── bootstrap.sh                 # installs Nix (Arch/others) and applies Home Manager
├── update.sh                    # nix flake update + home-manager switch
├── pkgs/
│   └── brave-origin-nightly.nix # Brave Origin Nightly from the official .deb
├── system/
│   └── essentials.sh            # host-only: Xlibre, Cinnamon Xorg + LightDM, pacman tweaks
├── modules/
│   ├── options.nix              # my.*.enable options (enable/disable categories)
│   ├── nix.nix                  # Nix/Home Manager settings, cache, GC, genericLinux
│   ├── flatpak.nix              # declarative Flatpak/Flathub/Sober via nix-flatpak
│   ├── shell.nix                # Bash, Starship, Zoxide, Direnv, Fzf, Bat, Eza, Btop, Tmux, Tealdeer
│   ├── git.nix                  # Git + Delta
│   └── packages/
│       ├── cli.nix
│       ├── dev.nix
│       ├── desktop.nix
│       ├── media.nix
│       ├── ai.nix
│       └── gaming.nix           # Steam, PrismLauncher, Moonlight, MangoHud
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

### 2. Host layer (Arch: Xlibre + Cinnamon Xorg + LightDM)

```bash
cd ~/nix-config
./system/essentials.sh
```

Log out/in (or reboot) to enter Cinnamon through LightDM/Xlibre.
Steam, Flatpak, Flathub and Sober are already handled by Nix in step 1.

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

Format the Nix files:

```bash
nix fmt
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
  gaming.enable = false;   # example: do not install Steam/PrismLauncher/Moonlight/MangoHud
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

### Add Flatpak apps

Add app IDs to `services.flatpak.packages` in `modules/flatpak.nix`:

```nix
packages = [
  "org.vinegarhq.Sober"
  "com.obsproject.Studio"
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
- **Steam**: installed from Nix (`pkgs.steam`) with extra env paths pointing to host graphics drivers (`/usr/lib/dri`, `/usr/lib32/dri`, `/usr/share/glvnd/egl_vendor.d`, ...). On Arch you no longer need native `steam`/`[multilib]` for it.
- **Flatpak/Sober**: managed in the **user** Flatpak installation by `nix-flatpak`. If you previously installed Sober system-wide (old script), you can remove the duplicate with `sudo flatpak uninstall org.vinegarhq.Sober`.
- **NVIDIA / NixGL**: on systems with proprietary NVIDIA, Nix GUI apps may need `nixGL` (or host driver paths) to use the dedicated GPU. By default they use Mesa/Intel or software rendering; system configuration (Xorg/Wayland/drivers) remains the distro's responsibility.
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
