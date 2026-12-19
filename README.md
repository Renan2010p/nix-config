# nix-config

**Modular, declarative and portable** configuration for user `renan`.

It contains two ways to use the same Home Manager profile:

1. **Full NixOS system** (`nixosConfigurations.renan`) — the whole OS is pure Nix: Xlibre X server, Cinnamon on Xorg + LightDM, NVIDIA legacy 470 (hybrid with Intel), Steam, Flatpak + Sober, Firefox Nightly, Brave Origin Nightly, Godot 4.8, **PS2DEV toolchain (R5900 `ee-gcc`, IOP, DVP, PS2SDK, gsKit, ps2client, ps2-packer)** and all user apps/dotfiles.
2. **Home Manager standalone** (`homeConfigurations.renan`) — for Arch Linux / other distros where Nix is installed on top of the distro. On Arch, `system/essentials.sh` handles only the host pieces Home Manager cannot manage (Xlibre, Cinnamon Xorg + LightDM, pacman tweaks).

## What it configures

### NixOS configuration (`nixos/configuration.nix`)

- **Boot**: Limine EFI, kernel `linuxPackages_latest` (7.3.x), kernel params matching the current machine, `/` on Btrfs (`compress=zstd:3`) and `/boot` on vfat via UUIDs from `nixos/hardware-configuration.nix`.
- **Hardware**: Intel iGPU + NVIDIA GeForce GT 710 using `nvidiaPackages.legacy_470` (`470.256.02`) with PRIME offload (`PCI:0:2:0` Intel, `PCI:1:0:0` NVIDIA), 32-bit graphics enabled.
- **Desktop**: **Xlibre** via `github:r1w1s1/xlibre-nixos` overlay (`xorg-server` attribute becomes `xlibre-xserver` 25.2.4), **Cinnamon on Xorg** (`services.desktopManager.cinnamon`), **LightDM**, default session `cinnamon`, XKB `br`/`abnt2`.
- **Apps/compilers at system level**: `programs.steam.enable`, `services.flatpak.enable`, Flatpak apps (Flathub + Sober) managed declaratively by the `nix-flatpak` Home Manager module, `programs.dconf.enable`, `gcc`, `clang`/`clang-tools` (clangd), `rustup` and `ps2dev`.
- **Locale/network**: `pt_BR.UTF-8`, `America/Sao_Paulo`, `br-abnt2` console keymap, NetworkManager.
- **User**: `renan` (groups `wheel`, `networkmanager`, `video`, `audio`, `input`, shell Bash, initial password `changeme` — change with `passwd` after first login).
- **Nix**: flakes enabled, `auto-optimise-store`, weekly GC (30 days), automatic monthly store optimisation, Home Manager integrated with `useGlobalPkgs` + `useUserPackages`.
- **PS2DEV**: package and session variables installed for both system and user (see below).

### Home Manager modules (shared by NixOS and standalone)

- **Shell**: Bash with larger history, aliases and `starship` (with Nerd Font), `zoxide`, `direnv` + `nix-direnv`, `fzf`, `bat`, `eza`, `btop`, `tmux`, `tealdeer`.
- **Git**: identity, `main` default branch, `pull.rebase`, `push.autoSetupRemote`, `rerere`, `git-lfs`, diffs with `delta`.
- **Flatpak (`modules/flatpak.nix`)**: `nix-flatpak` Home Manager module declares Flathub + Sober (`org.vinegarhq.Sober`) in the user installation, with weekly auto-updates.
- **PS2 (`modules/ps2dev.nix`)**: installs `ps2dev` and sets `PS2DEV`, `PS2SDK`, `GSKIT`.
- **VSCodium (`modules/vscodium.nix`)**: VSCodium with immutable Nix-managed extensions: **Zig** (`ziglang.vscode-zig`), **Error Lens** (`usernamehw.errorlens`), **Better C++ Syntax** (`jeff-hykin.better-cpp-syntax`, packaged in `pkgs/better-cpp-syntax.nix`) and **clangd** (`llvm-vs-code-extensions.vscode-clangd`); settings point `clangd.path`, `zig.path` and `zig.zls.path` to the Nix-provided binaries (`clang-tools`, `zig`, `zls`).
- **Rust (`modules/rust.nix`)**: installs `rustup` and provisions **stable** and **nightly** toolchains (stable as default) plus `rust-analyzer`, `rustfmt` and `clippy` via an idempotent systemd user service (`rustup-toolchains`, runs at login, never blocks boot); sets `RUSTUP_HOME`/`CARGO_HOME`.
- **Packages** split into togglable modules (`modules/options.nix`):
  - `cli`: terminal utilities, networking, files, monitoring.
  - `dev`: Python/uv, Node/pnpm, Go, C/C++, cmake/meson/ninja, gdb, clang + clang-tools (clangd), lld, Zig + ZLS, just, gh, **Godot 4.8-stable** (`godot_4_8`).
  - `desktop`: **Firefox Nightly** (`firefox-nightly-bin`), **Brave Origin Nightly** (`brave-origin-nightly-bin`), Discord, essential GNOME apps, Nerd Font JetBrains Mono, fontconfig, `~/.dmrc` with `Session=cinnamon`.
  - `media`: ffmpeg, mpv, vlc, yt-dlp, ImageMagick.
  - `ai`: opencode and llama.cpp.
  - `gaming`: Steam (standalone; on NixOS disabled in HM because `programs.steam` is used), PrismLauncher, Moonlight, MangoHud.
  - `ps2`: PS2DEV toolchain.

### PS2DEV toolchain (`pkgs/ps2dev.nix`)

Packages the official prebuilt PS2DEV release **v2.0.0** as a Nix derivation:

- **Emotion Engine (R5900)**: `mips64r5900el-ps2-elf-gcc` 15.2.0 and aliases `ee-gcc`, `ee-g++`, `ee-ld`, `ee-as`, `ee-objcopy`, `ee-strip`, `ee-objdump`, `ee-gdb`, etc.
- **IOP (R3000)**: `mipsel-none-elf-*` and aliases `iop-gcc`, `iop-g++`, etc.
- **DVP**: `dvp-as` and binutils.
- **SDK/libs**: `PS2SDK` (EE + IOP + `ports` with SDL2, zlib, etc.), `gsKit`, samples, `ps2client`, `fsclient`, `ps2-packer`, `ps2-packer-lite`, fixup/IRX/ADPCM tools.
- All host tools are patched to run on NixOS; wrappers set `PS2DEV`, `PS2SDK`, `GSKIT` and PATH automatically.
- Build-machine paths in `.pc`/`.cmake`/`.la`/ldscripts are rewritten to the Nix store path.
- `installCheckPhase` verifies `ee-gcc --version`, `ee-g++`, `pkg-config` and compiles/links a minimal PS2 ELF.

Quick check after `nixos-rebuild switch` or `home-manager switch`:

```bash
ee-gcc --version                       # mips64r5900el-ps2-elf-gcc 15.2.0
mips64r5900el-ps2-elf-gcc --version    # canonical name
iop-gcc --version                      # mipsel-none-elf-gcc
ps2client -h
echo $PS2DEV $PS2SDK $GSKIT
```

For a project flake/devShell:

```nix
{
  inputs.nix-config.url = "github:Renan2010p/nix-config";
  # ...
  devShells.x86_64-linux.default = pkgs.mkShell {
    buildInputs = [ inputs.nix-config.packages.x86_64-linux.ps2dev ];
  };
}
```

### VSCodium and Rust notes

- Extensions are fetched from the VS Code Marketplace during the Nix build and linked read-only (`mutableExtensionsDir = false`), so manual extension installs are disabled; add/remove them in `modules/vscodium.nix`.
- The **Zig** extension uses `zig` 0.17.1 and `zls` from Nix; **clangd** uses `clang-tools` (`clangd.path`); no runtime downloads are needed.
- `rustup` is installed from Nix. A systemd user service (`rustup-toolchains.service`, started at login) runs `rustup toolchain install` for `stable` and `nightly` on first run (idempotent afterwards; needs network once), sets `stable` as default and adds `rust-analyzer`/`rustfmt`/`clippy`. Check progress with `systemctl --user status rustup-toolchains`. Toolchains live in `~/.rustup` as usual, so `rust-toolchain.toml` works per project.
- To use only one toolchain or Nix-provided Rust instead, disable `my.rust.enable` in `home.nix`.

### Browsers

- **Firefox Nightly**: `nix-community/flake-firefox-nightly` (`firefox-nightly-bin`).
- **Brave Origin Nightly**: `pkgs/brave-origin-nightly.nix` from the official `.deb` (version `1.103.31`, same artifact as AUR `brave-origin-nightly-bin`). Update `version`, `url` and `hash` to bump.

### Host layer for Arch standalone (`system/essentials.sh`)

Only needed when not using the NixOS configuration:

- Adds the `xlibre-beta` repository and installs `xlibre-meta` (replacing `xorg-server`/`xorg-server-common`).
- Configures LightDM for `user-session=cinnamon` on Xorg.
- Ensures `Color`, `ILoveCandy`, `ParallelDownloads = 10` in `pacman.conf` (with backup) and enables `paccache.timer`.

## Build your own ISO / distro

The flake exposes a bootable live/installer ISO built from the same profile:

```bash
# Local build (needs Nix with flakes and ~20 GiB free)
nix build .#iso --print-build-logs
ls -lh result/iso/
# flash to USB (replace /dev/sdX!)
sudo dd if=result/iso/nixos-cinnamon-*.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

`nixos/iso.nix` builds a live ISO with:
- **Cinnamon on Xorg + LightDM** with **autologin** as user `renan` (passwordless sudo);
- **Xlibre** via the same overlay, with generic live drivers (`modesetting`, `amdgpu`, `nouveau`, `fbdev`);
- the full Home Manager profile (Firefox Nightly, Brave Origin Nightly, Steam, Godot, VSCodium + extensions, Zig/ZLS/clangd, rustup, PS2DEV toolchain, Flatpak/Sober via nix-flatpak);
- this repository inside the ISO at `/iso/nix-config` (so you can run `/iso/nix-config/setup.sh` from the live system to install onto a disk).

### GitHub Actions workflow

`.github/workflows/build-iso.yml` builds the ISO automatically and uploads it as a workflow artifact:

- Triggers: manual **Run workflow** (`workflow_dispatch`), pushes to `main`, and tags `v*`.
- Uses `wimpysworld/nothing-but-nix` to free runner disk space, installs Nix and runs `nix build .#iso`.
- Artifact name: `nixos-cinnamon-xlibre-<commit-sha>` (download from the workflow run's **Artifacts** section).
- On tags `v*`, the ISO is also attached to the **GitHub Release** (`softprops/action-gh-release`).

## Structure

```text
nix-config/
├── .github/workflows/build-iso.yml # GitHub Actions: builds .#iso and publishes artifact/release
├── flake.nix                    # inputs: nixpkgs, home-manager, firefox-nightly, nix-flatpak, xlibre-nixos
├── flake.lock                   # pinned versions (commit to Git)
├── home.nix                     # Home Manager profile (shared by NixOS and standalone)
├── bootstrap.sh                 # installs Nix on Arch/other distros and applies standalone HM
├── update.sh                    # nix flake update + home-manager switch (standalone)
├── setup.sh                     # NixOS ISO installer + post-install setup (wipes target disk)
├── nixos/
│   ├── configuration.nix        # full NixOS system: Xlibre, Cinnamon Xorg, Steam, Flatpak, PS2DEV...
│   ├── iso.nix                  # live/installer ISO (Cinnamon autologin, Xlibre, apps, repo on ISO)
│   └── hardware-configuration.nix # this machine (Btrfs root, vfat /boot, Limine, Intel+NVIDIA 470)
├── pkgs/
│   ├── brave-origin-nightly.nix # Brave Origin Nightly from the official .deb
│   ├── better-cpp-syntax.nix    # VSCodium extension jeff-hykin.better-cpp-syntax
│   └── ps2dev.nix               # PS2DEV v2.0.0 (R5900 ee-gcc, IOP, DVP, PS2SDK, gsKit...)
├── system/
│   └── essentials.sh            # Arch-only host layer (Xlibre, Cinnamon Xorg + LightDM, pacman tweaks)
├── modules/
│   ├── options.nix              # my.*.enable options
│   ├── nix.nix                  # Nix/HM settings, cache, GC
│   ├── flatpak.nix              # declarative Flatpak/Flathub/Sober via nix-flatpak
│   ├── ps2dev.nix               # PS2DEV package + env vars
│   ├── vscodium.nix             # VSCodium + Zig/Error Lens/Better C++/clangd
│   ├── rust.nix                 # rustup + stable/nightly toolchains
│   ├── shell.nix                # Bash, Starship, Zoxide, Direnv, Fzf, Bat, Eza, Btop, Tmux, Tealdeer
│   ├── git.nix                  # Git + Delta
│   └── packages/                # cli, dev, desktop, media, ai, gaming
└── README.md
```

## Installation

### Option A — NixOS (whole system)

#### Automated install from the NixOS ISO (`setup.sh`)

Boot the **NixOS installer ISO in UEFI mode** with network access. Put this repo on the live system (for example clone it, or pre-copy it to a USB stick), then run as root:

```bash
# if git is not available in the live ISO, use: nix-shell -p git
git clone git@github.com:Renan2010p/nix-config.git /root/nix-config
cd /root/nix-config

# Interactive: asks for target disk, confirmation and user password
./setup.sh

# Or choose the disk and skip confirmations (password stays "changeme")
./setup.sh --disk /dev/sda --yes
```

What `setup.sh` does:
1. Refuses USB target disks and wipes the selected internal disk (GPT: 1 GiB FAT32 ESP + Btrfs root).
2. Mounts everything at `/mnt`, copies the repo to `/home/renan/nix-config` and regenerates `nixos/hardware-configuration.nix` with `nixos-generate-config`.
3. Runs `nixos-install --flake /mnt/home/renan/nix-config#renan --no-root-passwd` (downloads inputs/packages and builds `ps2dev`, Xlibre, etc.).
4. Symlinks `/etc/nixos -> /home/renan/nix-config` (hostname is `renan`, so plain `sudo nixos-rebuild switch` works after boot).
5. Sets the chosen password for `renan` via `nixos-enter` + `chpasswd`, unmounts `/mnt` and offers to reboot.

> The ISO must be UEFI (Limine EFI) and needs internet to fetch flakes/packages. `--yes` leaves the initial password as `changeme`.

#### Manual NixOS install / switching

> `nixos/hardware-configuration.nix` is pre-filled for the current machine (Intel 4th gen + NVIDIA GT 710, `/dev/sda2` Btrfs root, `/dev/sda1` vfat `/boot`, Limine EFI). On another machine, regenerate it with `nixos-generate-config`.

From a NixOS installer or an existing NixOS system:

```bash
git clone git@github.com:Renan2010p/nix-config.git ~/nix-config
cd ~/nix-config

# Review hardware-configuration.nix (disk UUIDs, bootloader) before installing!
sudo nixos-install --flake ~/nix-config#renan
```

From an existing NixOS system to switch to this configuration:

```bash
sudo nixos-rebuild dry-build --flake ~/nix-config#renan   # evaluate without switching
sudo nixos-rebuild boot --flake ~/nix-config#renan        # prepare next boot generation
sudo nixos-rebuild switch --flake ~/nix-config#renan      # apply now
```

After first login:

```bash
passwd          # only needed if initial password is still "changeme"
ee-gcc --version
clang --version && gcc --version
rustup toolchain list       # stable (default), nightly
```

Notes:
- The configuration uses the **NVIDIA legacy 470** driver (`hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.legacy_470`) with PRIME offload to the Intel iGPU, matching the current Arch setup. Xlibre comes from the `xlibre-nixos` overlay.
- If you change GPUs or disks, edit `nixos/hardware-configuration.nix` and the `hardware.nvidia` block.
- To update the system: `sudo nixos-rebuild switch --flake ~/nix-config#renan` (or `nix flake update` first).

### Option B — Arch Linux / other distros (standalone Home Manager)

Requirements: Linux `x86_64`, systemd, internet, ~5 GB free for the Nix store.

```bash
git clone git@github.com:Renan2010p/nix-config.git ~/nix-config
cd ~/nix-config
./bootstrap.sh          # installs Nix (pacman on Arch / official installer elsewhere) + applies HM
exec bash -l
```

On Arch, for Xlibre + Cinnamon Xorg + LightDM + pacman tweaks (host layer):

```bash
./system/essentials.sh
```

On other distros the script installs Cinnamon/LightDM with the distro Xorg and skips Xlibre.
Steam, Flatpak, Flathub, Sober, PS2DEV, browsers, Godot and the rest are already installed by Nix.

> Reapply after edits: `home-manager switch --flake ~/nix-config#renan`
> Update all flake inputs: `./update.sh`
> Format Nix files: `nix fmt`

## Daily usage / customization

- Disable categories in `home.nix`:
  ```nix
  my = {
    gaming.enable = false;
    ps2.enable = false;
    # ...
  };
  ```
- Add packages in `modules/packages/<category>.nix`.
- Add Flatpak apps in `modules/flatpak.nix` (`services.flatpak.packages`).
- Change user: update `flake.nix` (`homeConfigurations.renan`, `nixosConfigurations.renan`), `home.nix` (`username`, `homeDirectory`), `nixos/configuration.nix` (`users.users.renan`, `home-manager.users.renan`) and `bootstrap.sh`/`update.sh` env vars.

## Validation (QEMU / NixOS ISO)

The installer was tested end-to-end in a UEFI QEMU/KVM VM booted from the official NixOS minimal ISO (`27.05pre1143916.23bf328`, kernel 7.3.9) with a 40 GiB virtio disk:

- `setup.sh --disk /dev/vda --yes` partitioned/formatted the disk, copied the repo to `/home/renan/nix-config`, generated `hardware-configuration.nix`, and `nixos-install --flake ...#renan` finished with `NixOS installation complete!`.
- The installed system booted via Limine and LightDM/display-manager started.
- Login as `renan` (password `changeme` with `--yes`) worked; verified inside the installed system:
  - `/etc/nixos -> /home/renan/nix-config`, hostname `renan`, `nix-daemon` active;
  - `ee-gcc --version` / `mips64r5900el-ps2-elf-gcc --version` → GCC 15.2.0; `iop-gcc --version` → 15.2.0; `ps2client` available;
  - `gcc --version` → 16.2.0; `clang --version` / `clangd --version` → 21.1.8; `zig version` / `zls --version` → 0.17.1;
  - `rustup toolchain list` → `stable-x86_64-unknown-linux-gnu (active, default)` and `nightly-x86_64-unknown-linux-gnu`;
  - VSCodium extensions installed: `ziglang.vscode-zig`, `usernamehw.errorlens`, `jeff-hykin.better-cpp-syntax`, `llvm-vs-code-extensions.vscode-clangd`, plus `~/.config/VSCodium/User/settings.json`.
- `sudo nixos-rebuild switch` inside the installed system successfully built and switched to the next generation (the final live unit-restart step was interrupted in the VM after the system profile and boot entry were already updated).

## Notes

- **First activation / rebuild**: downloads packages and builds `ps2dev`, Xlibre, the Better C++ Syntax VSIX and other non-cached packages (several minutes). On first switch, `rustup` also downloads the stable and nightly toolchains (network required once).
- **VSCodium**: extensions managed declaratively in `modules/vscodium.nix`; `zig`, `zls` and `clang-tools` are installed in `modules/packages/dev.nix` and referenced by absolute Nix store paths in the settings.
- **PS2DEV** is the official prebuilt v2.0.0 tarball repackaged for Nix; R5900 GCC is 15.2.0. To bump, change version/url/hash in `pkgs/ps2dev.nix`.
- **Brave Origin Nightly** is pinned to `1.103.31`; **Firefox Nightly** updates through `nix flake update`.
- **Godot**: `godot_4_8` is the latest stable release (4.8-stable, Dec 2026).
- **NVIDIA / NixGL**: on standalone Arch, Nix GUI apps may need `nixGL` to use the dedicated GPU; on NixOS the system drivers are used directly.
- **Flatpak/Sober**: managed in the user Flatpak installation by `nix-flatpak`. If you previously installed Sober system-wide, remove the duplicate with `sudo flatpak uninstall org.vinegarhq.Sober`.
- **Sandbox**: `sandbox = true` is the default; if a distro reports sandbox issues in standalone mode, set `sandbox = false` in `/etc/nix/nix.conf` and restart `nix-daemon.service`.
