# MolnixOS v2 — one declarative MolniOS for NixOS, macOS, Arch, Debian and Alpine

> Status (2026-11-05): **phase 1–2 implemented on branch
> `claude/multi-repo-nix-config-plan-2ht9kl`** of `molnixos` and
> `molnios-install`. Every host evaluates (see [Test results](#9-test-results));
> a real install was run end-to-end on Ubuntu 24.04. Nothing was tested on real
> macOS, Arch or Alpine hardware yet — see [Phase 3](#phase-3--real-hardware-not-done).
>
> This file is written so a person **or another AI** can continue the work:
> [§11](#11-handoff-how-to-continue) lists the conventions and commands.

---

## 1. TL;DR

| Before (v1) | After (v2) |
|---|---|
| 3 nix repos/attempts: `molnixos` (NixOS), `maconlyos` (macOS, broken), installer with shell package lists for Arch/Debian (Alpine: "coming soon") | **One flake** (`molnixos`) with `nixosConfigurations`, `darwinConfigurations`, `homeConfigurations`, `systemConfigs` — one folder per machine in `hosts/` |
| Installer runs everything as root, symlinks by hand, `--impure` everywhere | Installer runs as the user, `sudo` only for package managers / activation; **no `--impure`** |
| Package lists duplicated per distro in bash | **One registry** (`modules/home/registry.nix`): each app says where nix works and what the distro package is called |
| One big `user.nix`, user name in every config | **Users** (`users/<login>.nix`, the file name *is* the login) + **profiles** (`profiles/gaming.nix`, `dev.nix`, … apps + modules for any OS) |
| Pinned versions, update = several manual steps | **Latest by default** (`nix flake update` on every run) and **`molnios --update`** = installer, repos, flake inputs, every distro package, switch |
| "If nix can't, do it by hand" | **Presets**: `nix` (default), `hybrid` (GUI apps from the distro), `native` (no nix at all: distro packages + plain symlinks, generated from the same data) |

Repositories keep their roles — nothing was merged that is not nix code:

```
molnios-install  ── bootstrap: detects OS, installs nix, clones, applies
molnixos         ── THE flake: all nix code for every OS (maconlyos merged in)
molnios-shared   ── dotfiles, scripts, images, sfx (unchanged, read live)
molnios-media-*  ── wallpapers (optional clones)
molnios-windows  ── Windows stays separate: nix does not run on Windows
maconlyos        ── superseded by molnixos/hosts/ManiacPC (archive after testing)
```

---

## 2. What exists today (analysis of all 7 repos)

| Repo | Files | What it is | State |
|---|---|---|---|
| `molnixos` | 123 | NixOS flake: `configuration.nix` + `hardware/` + `pkgs/` (DE modules) + `system/` + `home/dots/` (≈60 Home Manager modules) + `build/` (derivations) | **Works** (evaluated: 41 s, see §9). Needs `--impure`. |
| `maconlyos` | 16 | nix-darwin flake | **Does not evaluate** (parse error + missing file, §3). |
| `molnios-install` | 13 | Bash installer: NixOS / macOS via nix; Arch/Debian via pacman/apt lists; Alpine stub | Works on NixOS; several bugs (§3). |
| `molnios-shared` | 398 (39 MB, 26 MB cursors) | Dotfiles for Hyprland (Lua), niri (KDL), fish/zsh, kitty/wezterm, waybar, rofi, swaync, noctalia…; ≈70 scripts | Healthy. Read *live* by nix via out-of-store symlinks. |
| `molnios-media-static` | 126 | Wallpapers (~711 MiB) | Fine. |
| `molnios-media-dynamic` | 0 on GitHub | Video wallpapers (~2.1 GiB) — the GitHub mirror is empty; v1 clones it from Codeberg | Check the mirror. |
| `molnios-windows` | 22 | `install.ps1` + Chocolatey `packages.config` + copies of shared configs | Bugs (§3). Out of nix scope. |

Your local attempt `H:\UNIXMoved\dev\molnixos_v2` could **not** be read: the
computer offers its folders to local sessions only (Remote Control list shows
`MolniPC` folders as unavailable to cloud sessions). If it has ideas worth
keeping, compare it against this branch.

---

## 3. Bugs found (verified, with where they are fixed)

Verified = reproduced by evaluation, by `nix-instantiate --parse`, by reading
the upstream option source, or by a test. "Fixed" = fixed in this branch.

### maconlyos (did not evaluate at all)
| # | Bug | Proof | Status |
|---|---|---|---|
| M1 | `flake.nix` imports `./darwin-configuration.nix`; the file is `configuration.nix` | `ls` | Fixed (rewritten as `hosts/ManiacPC`) |
| M2 | Typographic quotes `“Dark”` in `system/macos.nix` | `nix-instantiate --parse`: *syntax error, unexpected invalid token* | Fixed |
| M3 | `{ config, pkgs } :` without `...` — module cannot load | NixOS module rules | Fixed |
| M4 | `services.nix-daemon.enable` was removed from nix-darwin (use `nix.enable`) | [Determinate blog](https://determinate.systems/blog/nix-darwin-updates/) | Fixed |
| M5 | `networking.extraHosts` does not exist in nix-darwin | grep of nix-darwin `modules/` | Fixed (marker block in `/etc/hosts`) |
| M6 | `AutomaticallyInstallMacOSUpdates` is under `SoftwareUpdate`, not `NSGlobalDomain`; iCal option is `"first day of week"` | nix-darwin `modules/system/defaults/*.nix` | Fixed |
| M7 | `system.primaryUser` missing (required for per-user defaults/homebrew since nix-darwin PR #1341) | nix-darwin source | Fixed |
| M8 | No `flake.lock` (`.gitignore` has `*.lock`) → not reproducible | `git ls-files` | Fixed (one shared lock) |
| M9 | `variables.zsh` = `${shared}/.zshrc`, real file is `config/zsh/.zshrc`; `qbittorrent` misses `.ini` | `ls` | Fixed (shared variables) |
| M10 | `builtins.fetchurl` without hash for qBittorrent themes and sweeper (impure; sweeper from a different repo/branch than NixOS) | code | Fixed (pinned `sweeper` input; themes via the same runtime timer as Linux) |
| M11 | Cask `logi-g-hub` does not exist → `logitech-g-hub` (Intel, needs Rosetta 2) | [formulae.brew.sh](https://formulae.brew.sh/cask/logitech-g-hub) | Fixed |
| M12 | Cask `whisky`: project archived 2025-05-11 | [Whisky-App/whisky](https://github.com/Whisky-App/whisky) | Removed (fork noted) |
| M13 | `songrec`, `temurin-bin-8`, `fishPlugins.fzf-fish` unavailable/broken on aarch64-darwin | evaluation errors | Fixed (filtered) |

### molnios-install v1
| # | Bug | Status |
|---|---|---|
| I1 | Both media repos cloned into the **same** folder: the second is skipped, or with `-f` deletes the first | Fixed + test (`media_sync`) |
| I2 | `update()` on Arch/Debian runs `home-manager switch --flake $SHARED_NIX_PATH#main`, but `SHARED_NIX_PATH` is only set on NixOS → `#main` of an empty path | Fixed (v2 flow) |
| I3 | Whole script re-execs as root; user-level tools then run as root | Fixed (runs as user, `sudo` per command) |
| I4 | Hard-coded `/nix/var/nix/profiles/per-user/al1h3n`; `chown -R $USER $HOME` on every run | Removed |
| I5 | `-f` on NixOS deletes `/etc/nixos/*configuration.nix` | Removed |
| I6 | Alpine: `packages_apk` = "Coming soon" | Implemented |
| I7 | `timedatectl set-local-rtc 1` forced on every non-NixOS machine | Removed (dual-boot choice, see `modules/nixos/system/time.nix`) |
| I8 | Sweeper downloaded with `curl` from a branch, no pin | Now the pinned flake input on every OS |

### molnixos
| # | Finding | Status |
|---|---|---|
| X1 | Needs `--impure`: `builtins.readFile`/`source =` on absolute `/etc/nixos/shared/...` paths (hosts, rofi, qbittorrent, matugen, wallust, sheldon, mangohud) | Fixed: those read the `molnios-shared` **flake input**; live files stay out-of-store symlinks |
| X2 | `apple-fonts` input downloads Apple's `.dmg` files **during evaluation** (eval needs Apple's CDN) | Documented; tests stub it. Consider fetching fonts in a normal derivation |
| X3 | `home/dots/sddm.nix` is a NixOS module inside the Home Manager folder | Moved to `modules/nixos/desktop/` |
| X4 | `icons-src.nix` uses `builtins.fetchTarball` of `master` without hash (impure, re-fetched hourly) | Open (module is off) — pin with `fetchFromGitHub` + hash |
| X5 | `system/packages/molnios-install.nix`: `builtins.fetchurl` without hash (not imported) | Removed 2026-12 (the `molnios` command in `modules/home/core.nix` replaces it) |
| X6 | `channel = "stable"` switch was dead (`nixpkgs-stable.follows = nixpkgs`) | Removed; one channel |
| X7 | **Security:** `sudo` NOPASSWD for `nvim`, `ln`, `systemctl` (`sudo nvim` = passwordless root shell; `sudo ln` can replace any system file) | **Open — your decision.** Recommendation: keep NOPASSWD only for `nixos-rebuild`, `reboot`, `poweroff` |
| X8 | `system.autoUpgrade` runs `nix flake update` as root in your checkout daily → uncommitted `flake.lock` changes | Kept; consider updating in CI instead |
| X9 | `hardware/amd.nix` uses `hardware.opengl.*` (renamed to `hardware.graphics` in 24.11) and `amdgpu-pro` | Fixed 2026-12: Mesa + `hardware.amdgpu.*`, evaluated |

### molnios-windows
| # | Bug | Status |
|---|---|---|
| W1 | `install.ps1` copies `config\fastfetch\config.jsonc`, `config\prismlauncher\prismlauncher.ini`, `config\nvim\*` — the files are `config\fastfetch.jsonc`, `config\prismlauncher.ini`, `config\lazyvim\` | Open (3 failing `Copy-Item`) |
| W2 | `rm -r -fo C:\ProgramData\chocolatey` right before installing Chocolatey | Open |
| W3 | Copies of shared configs drift (`wezterm`, `yazi` differ from `molnios-shared`) | Open — read them from `molnios-shared` |

### molnios-shared
| # | Finding | Status |
|---|---|---|
| S1 | NVIDIA env vars hard-coded in `hyprland/modules/env.lua` and `niri/modules/env.kdl` (README tells AMD users to delete them) | Phase 4: generate per host from `molni.host.gpu` |
| S2 | fish aliases `ml`, `gi`, `pa` call `/usr/local/bin/*.sh` (v1 layout) | Fixed (see R1) |
| S3 | `/home/al1h3n/...` hard-coded in noctalia-v5.toml, qbittorrent.ini, swaync/wlogout noctalia.css | Fixed: `@HOME@` templates rendered per user |

### Code review of this branch (open items)
| # | Finding | Next step |
|---|---|---|
| R1 | v1 linked `/usr/local/bin/{molnios,gooker}.sh`; v2 does not, so fish aliases `ml`, `gi`, `u`, `pa` break | **Fixed**: `molnios` on PATH (Home Manager), aliases in molnios-shared use it and `$scripts/` |
| R2 | On Arch/Debian/Alpine, `/etc/hosts` and `/etc/ly/config.ini` are no longer applied (v1 linked them) | system-manager `environment.etc` (`replaceExisting`) for Arch/Debian; installer step for Alpine |
| R3 | `--preset native` uses `fallback/<template>/`, not the user's own host | Export fallback for every host, or ship the resolver to the installer |
| R4 | First macOS run evaluates the user-owned git flake as root (`sudo nix run`), which may hit git's ownership check | Test on real macOS; if needed, build as the user and only activate as root |
| R5 | The installer runs 4–5 separate `nix eval`s of the same host info (~10 s each) | One eval that prints all sections |
| R6 | `-h` meant "Home Manager only" in v1, now it means help; v1's `-r/--remove` is gone | Document, or add `--home-only` / `--remove` |

---

## 4. Free alternatives checked first (don't build a second bicycle)

| Need | Chosen (free, open source) | Also considered | Why |
|---|---|---|---|
| Dotfiles + user packages on every OS | **Home Manager** (standalone + as module) | chezmoi, GNU Stow, dotter (Rust) | Already used; declarative packages *and* files; runs on all 5 targets |
| System settings on macOS | **nix-darwin** | — | De-facto standard |
| Homebrew itself on macOS | **nix-homebrew** | official `install.sh` | Declarative, adopts existing installs (`autoMigrate`) |
| `/etc` + systemd on Arch/Debian | **system-manager** (numtide, Rust, 1.0 Jan 2026) | Ansible, plain scripts | NixOS-style modules on other distros; only touches `/etc` and systemd, by design |
| Installing nix | **NixOS/nix-installer** (Rust, beta since Nix 2.34) | Determinate installer, classic `install.sh`, Lix installer | Determinate's installer installs only Determinate Nix since 2026; the NixOS fork installs upstream Nix and uninstalls cleanly. Alpine: `apk add nix` (OpenRC service) |
| GPU drivers for nix apps on other distros | **Home Manager `targets.genericLinux.gpu`** | nixGL | Built in, auto-enabled with `targets.genericLinux.enable` |
| Switching CLI | **nh** (Rust) added as optional tool | nixos-rebuild, darwin-rebuild, home-manager | Same command on every OS with diffs; installer still uses the official CLIs |
| Declarative *native* packages | **own registry + 40 lines of bash** | metapac (Rust, multi-backend) | metapac has no `apk` backend (checked docs.rs listing); the registry also drives nix and symlinks, which metapac does not. metapac could become an extra backend later |
| Shell tests | **bats-core** | home-made runner | Standard |

---

## 5. Architecture

### 5.1 Data flow

```
hosts/<name>/default.nix          plain data: os, system, user, preset, apps = [ ... ]
        │
        ▼
lib/resolve.nix  (pure function, 28 unit tests)
        │   for every app: registry entry + os + preset + overrides
        │   ──► source: "nix" | "native" | skip (+ reason)
        ▼
lib/default.nix  builders                         lib.hosts.<name> (plain data)
  ├─ nixos  → nixosConfigurations.<name>                 │
  ├─ darwin → darwinConfigurations.<name>                │ read by the installer
  │            (native apps → homebrew.casks/brews/mas)  │ with `nix eval`
  ├─ distro → homeConfigurations."<user>@<name>"         ▼
  └─ arch/debian → systemConfigs.<name>          pacman / apt / apk install
```

### 5.2 Layout of `molnixos` (v2)

| Path | Was | Purpose |
|---|---|---|
| `flake.nix` | `flake.nix` | Inputs (unchanged + 4 new), outputs generated from `hosts/` |
| `lib/resolve.nix` | — | Pure decision: which app comes from where |
| `lib/default.nix` | — | Loads hosts/users/profiles, one context per (host, user), builders, `molni` argument |
| `lib/profiles.nix` | — | Stacks profiles + host + user (lists add up, last scalar wins) |
| `users/<login>.nix` | `variables.nix` (username) | One person: profiles, apps, dotfiles. File name = login |
| `profiles/*.nix` | `home/dotfiles.nix`, `home/user.nix` | Bundles: base, dev, desktop, hyprland, niri, gaming, connections, media, ... |
| `lib/variables.nix` | `variables.nix` | The old `variables` attrset, rebuilt per host (all v1 modules work unchanged). Marks each path LIVE (checkout) or STORE (flake input) |
| `hosts/MolniPC/` | `configuration.nix`, `variables.nix` | NixOS desktop (paths kept at `/etc/nixos/...`) |
| `hosts/ManiacPC/` | `maconlyos/configuration.nix` | MacBook |
| `hosts/example-{arch,debian,alpine}/` | — | Templates the installer copies |
| `modules/home/registry.nix` | `home/dotfiles.nix`, `home/user.nix` | Every app: where nix works, native names, services |
| `modules/home/core.nix` | `home/variable-links.nix` | `molni.links`, `molni.fallbackLinks`, registry packages, warnings, `host.json` |
| `modules/home/apps/*.nix` | `home/dots/*.nix` | App configs (made cross-platform, see below) |
| `modules/nixos/{system,hardware,desktop}/` | `system/`, `hardware/`, `pkgs/` | NixOS modules (unchanged except paths) |
| `modules/darwin/` | `maconlyos/system/` | macOS modules (fixed) |
| `modules/system-manager/` | — | `/etc/nix/nix.conf` + caches, sweeper timer on Arch/Debian |
| `pkgs/` | `build/` | Custom derivations |
| `tests/` | — | `unit.nix`, `eval-all.sh`, stubs |
| `tools/export-fallback.nix` | — | Writes `fallback/<host>/` for the no-nix preset |

### 5.3 How an app module became cross-platform (pattern)

```nix
{ pkgs, lib, molni, ... }: {
  # 1. Package: only when it comes from nixpkgs on this host.
  programs.librewolf.package = if molni.useNix "librewolf" then pkgs.librewolf else null;
  # 2. Linux-only bits behind a flag.
  xdg.mimeApps = lib.mkIf molni.isLinux { ... };
  systemd.user.services.x = lib.mkIf molni.hasSystemd { ... };
  # 3. Live dotfile links, also used by the no-nix preset.
  molni.links.".config/kitty/kitty.conf" = "config/kitty/kitty.conf";
}
```

---

## 5.4 Users, profiles and updates

```
hosts/MolniPC/default.nix    machine: os, hardware, role profiles [ "hyprland" "niri" ]
users/al1h3n.nix             person:  profiles [ "base" "dev" "gaming" ... ], apps, dotfiles
profiles/gaming.nix          bundle:  apps [ "steam" "gamemode" ... ] (+ modules per OS)
```

- **No hard-coded nickname.** The login is the *file name* of `users/<login>.nix`.
  A host gets every user in `users/` unless it lists `users = [ ... ]`; the
  installer writes that line (and `users/<you>.nix` from `users/_template.nix`)
  for a new machine. The four dotfiles that had `/home/al1h3n/...` in them
  (noctalia, qBittorrent, the SwayNC/wlogout colour imports) are now templates
  with `@HOME@`, rendered per user by `molni.templates`.
- **Layering** (`lib/profiles.nix`): host profiles → host file → user profiles
  → user file. Lists add up (`apps`, `homeModules`, `nixosModules`,
  `darwinModules`, `systemModules`), attrsets merge (`sources`, `links`,
  `templates`, `dotfiles`), anything else: the last one wins. A profile is a
  name (`profiles/<name>.nix`), a path (`./my-profile.nix` next to a host or
  user) or an inline attrset; profiles can include profiles. See
  `profiles/_example.nix`.
- **Different dotfiles per person**: `dotfiles = { repo = "you/dots"; path = ...; }`
  in a user or profile; the installer clones that repo. One app's config file:
  `links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; }`.
  Nothing in Home Manager reads the dotfiles while evaluating any more (they
  are live links or templates), so any repo works. Only the system-wide hosts
  list (NixOS/macOS) is read from the `molnios-shared` flake input.
- **System parts come with apps**: a registry entry can carry `nixos`,
  `darwin` and `systemManager` modules, e.g. `steam` imports
  `programs.steam` on NixOS, is `pacman -S steam` on Arch and a cask on
  macOS. So a profile like `gaming` means the same thing on every OS.
- **Groups from the old `user.nix`**: `multimedia`, `utilities`, `fun`,
  `anifetch`, `study`, `notes`, `gaming-tools`, `art`, `social`, `sharing`,
  `remote-desktop`, `security` (registry apps), bundled by the profiles
  `base dev desktop hyprland niri gaming connections virtualization media
  study art social fun security utilities`.
- **Latest versions**: every run does `nix flake update` (`--locked` to keep
  the lock); flake inputs track branches (nixos-unstable, Home Manager
  master...); qBittorrent themes and agent skills fetch their latest release
  at runtime; Homebrew runs `brew update` + `brew upgrade` on every darwin switch.
- **`molnios --update`** (the `molnios` command is on PATH via Home Manager,
  aliases `u` and `ml` in fish/zsh): pulls the installer (and restarts it if
  it changed), molnixos, your dotfiles, downloaded wallpapers → `nix flake
  update` → `pacman -Syu` + AUR / `apt-get upgrade` / `apk upgrade` → switch.
  `topgrade` (app in `base`) covers everything else (flatpak, cargo,
  firmware…) and calls `molnios --update` for the MolniOS part.
- Arch never gets a partial upgrade: installs use `pacman -Syu --needed`.

## 6. Capability matrix — what nix does on each OS

`nix` = nixpkgs via Home Manager/NixOS/nix-darwin · `native` = distro package
manager (or Homebrew) · `—` = skipped with a warning. Derived from
`registry.nix` (preset `nix`); `hybrid` turns every `gui` app into native where
a native name exists.

| App / area | NixOS | macOS | Arch | Debian 13 | Alpine | Why |
|---|---|---|---|---|---|---|
| Dotfiles (all) | nix | nix | nix | nix | nix | Home Manager, live symlinks into molnios-shared |
| fish, zsh | nix | nix | **native** | **native** | **native** | A login shell in `~/.nix-profile` breaks logins if nix breaks and is not in `/etc/shells` |
| kitty, wezterm, lazyvim, yazi, lsp, cli tools | nix | nix | nix | nix | nix (hybrid: kitty native) | |
| Hyprland | nix | — | **native** | nix | **native** | Rolling distros ship current Hyprland; Debian's is too old for the Lua config |
| hyprglass plugin | nix | — | — | nix | — | Must be built against the exact Hyprland that loads it |
| hyprlock | nix | — | **native** | **—** | **native** | Password check needs setuid `unix_chkpwd` via PAM; nix cannot install that. Debian: no package known → use noctalia lock |
| niri | nix (NixOS module) | — | **native** | nix | nix | |
| brightnessctl, blueman | nix | — | **native** | **native** | **native** | udev rules / system D-Bus |
| Thunar (+gvfs) | NixOS module | — | **native** | **native** | **native** | gvfs is a system service |
| virt-manager (+libvirt) | nix | — | **native** + `libvirtd.socket` | **native** | **native** + OpenRC `libvirtd` | Daemon is a system service |
| Steam, gamemode | NixOS module | cask (host) | **native** (+multilib) | **native** | — | 32-bit libs, udev, FHS |
| Tailscale | NixOS module | — | **native** + service | — | **native** + OpenRC | Debian: needs Tailscale's apt repo |
| LibreWolf / Firefox | nix | **cask** | nix | nix | nix (hybrid: native) | nixpkgs builds them for Linux only |
| OBS | nix | **cask** | nix | nix | nix | |
| systemd user units (noctalia live colors, airpods, timers) | yes | — | yes | yes | — | Alpine has no systemd |
| `/etc/nix/nix.conf`, sweeper timer | NixOS | nix-darwin | system-manager | system-manager | installer | |
| GPU drivers for nix GUI apps | NixOS | n/a | HM gpu module | HM gpu module | prefer hybrid | |
| Kernel, bootloader, drivers, display manager | NixOS | n/a | native (manual) | native (manual) | native (manual) | Not yet automated (§8 phase 4) |

---

## 7. Presets

| Preset | When | What happens |
|---|---|---|
| `nix` (default) | You want maximum reproducibility | nixpkgs wherever it works; native only where the registry says nix cannot (`prefer`, or `nix` list excludes the OS) |
| `hybrid` | Smaller `/nix`, distro GPU stack, Alpine | Same, plus every `gui = true` app with a native name comes from the distro |
| `native` | Nix not wanted/possible | No nix. `fallback/<host>/` text files (generated from the same registry with `nix run .#export-fallback`) → distro packages + `ln -s` links. Apps that need nix are listed in `skipped.txt` |

Per app, a host can force `sources.<app> = "nix" | "native" | "skip"`.

---

## 8. Phases

### Phase 1 — one flake (done)
- [x] Move molnixos into `modules/` + `hosts/` with `git mv` (history kept).
- [x] Rebuild `variables` from host files (no module rewrites needed).
- [x] Remove `--impure` (flake input for eval-time reads).
- [x] Port maconlyos into `hosts/ManiacPC` + `modules/darwin`, fix M1–M13.
- [x] Registry + resolver + presets; example hosts for Arch/Debian/Alpine.
- [x] system-manager config (nix.conf + caches, sweeper).
- **Acceptance:** `tests/eval-all.sh` passes for every host ✔.

### Phase 2 — installer v2 (done)
- [x] `molnios-install/molnios.sh` + `lib/*.sh`, v1 kept in `deprecated/v1/`.
- [x] Nix install per OS, clone, host creation from template, native packages + services, switch, GPU setup, login shell, no-nix preset.
- [x] bash 3.2 compatible (stock macOS), `shellcheck` clean, `--dry-run`.
- **Acceptance:** bats unit tests ✔, end-to-end install on Ubuntu ✔ (§9).

### Phase 3 — real hardware (not done)
Run on real machines, in this order, and fix what breaks:
1. **MolniPC (NixOS):** `nixos-rebuild build --flake /etc/nixos/molnixos#MolniPC` first, compare with `nvd diff /run/current-system result`. Expected differences: none in packages except `nh`/`nvd`/`nom`.
2. **ManiacPC (macOS):** fresh user, `molnios.sh`. Watch: nix-homebrew `autoMigrate`, `homebrew.onActivation.cleanup = "zap"` (removes unlisted casks!), `/etc/hosts` block.
3. **Arch VM**, **Debian 13 VM**, **Alpine VM** with the example hosts: `molnios.sh -y`. Watch: AUR helper missing, `non-nixos-gpu-setup`, Hyprland session from nix on Debian (needs a `.desktop` in `/usr/share/wayland-sessions`).
4. Run `tests/verify-native.sh` (online) to check every native package name.
5. Commit `fallback/` from `nix run .#export-fallback` and test `--preset native` on one VM.

### Phase 4 — deeper integration (proposed)
- Display manager (ly) + Wayland session files on other distros via system-manager `environment.etc`.
- `molni.host.gpu = "nvidia" | "amd" | "intel"` → generate the env block for Hyprland/niri instead of hard-coding NVIDIA (S1), and set `targets.genericLinux.gpu.nvidia` on distros.
- `molnios` and `gooker` on PATH from Home Manager (S2); `molnios status` reading `~/.config/molnios/host.json`.
- launchd agents on macOS for the two runtime timers (qBittorrent themes, agent skills).
- CI: GitHub Actions running `nix flake check`, `tests/eval-all.sh`, bats and `tests/e2e.sh` on `ubuntu-latest`; weekly `nix flake update` PR instead of `autoUpgrade` editing the lock as root (X8).
- Windows: fix W1–W3; read configs from molnios-shared; optionally `winget configure` (DSC) instead of Chocolatey.

---

## 9. Test results

Bugs the tests caught while building v2 (all fixed): the last native package
was dropped (`nix eval --raw` has no trailing newline); `apt install zsh`
hung on a dpkg prompt because the nix installer edits `/etc/zsh/zshrc`; the
login-shell step found the nix copy of fish first; an unknown `os` silently
skipped every app; the shell wrapper `run` clashed with bats' `run`.

All run in this session's Linux container (x86_64, Nix 2.34.6). macOS and the
other distros were **evaluated**, not booted.

| Test | Result | Time |
|---|---|---|
| Resolver + profile unit tests (`tests/unit.nix`, 39 cases) | 39/39 pass | 0.08 s |
| `nixosConfigurations.MolniPC` → toplevel drv | pass | 40 s |
| `darwinConfigurations.ManiacPC` → system drv | pass | 24 s |
| `homeConfigurations` Arch / Debian / Alpine | pass ×3 | 22–27 s each |
| `systemConfigs` Arch / Debian | pass ×2 | 17–18 s each |
| Installer `shellcheck -x` | clean | — |
| Installer bats tests (25 cases) | 25/25 pass | ~5 s |
| End-to-end install on Ubuntu 24.04 (`tests/e2e.sh`: user file, apt native fish/zsh, Home Manager switch, live links, `@HOME@` template, `molnios` on PATH, login shell, `--update` upgrading all apt packages) | 13/13 pass | 22 s install, 15 s update (warm nix store) |
| Second user on the same host with own profiles, dotfiles repo/path and a link override | correct per-user configs | — |
| MolniPC after the refactor: Steam, GameMode, Hyprland, niri, libvirt, Tailscale, WARP, Sunshine, Syncthing still enabled (now via profiles) | all true | — |
| Dry runs: new Debian host (`--preset nix`) and `--preset native` | correct command lists | — |

Baseline for comparison: the **v1** molnixos config evaluated in 41 s;
maconlyos v1 did not parse.

Sandbox notes (why tests have switches): this container blocks GitHub tarball
downloads and Apple's CDN, so `MOLNI_GIT_FETCH=1` re-points locked inputs at
the same commits via git, and `MOLNI_STUB_FONTS=1` stubs `apple-fonts`.
Neither is needed on a normal machine or GitHub Actions.

---

## 10. Risks and open questions

1. **system-manager tracks nixos-unstable** and checks the nixpkgs release
   (`supportedReleases = [ "26.11" ]` today). If molnixos ever moves to a
   stable channel, pin `system-manager/release-XX.YY` too.
2. **Darwin `cleanup = "zap"`** uninstalls every cask not listed. Safe once the
   lists are right; use `"none"` for the first run if unsure.
3. **Alpine + nix GUI apps** need GPU drivers that the HM module links via
   systemd-tmpfiles; Alpine has OpenRC → the hybrid preset avoids it.
4. **Native names marked `# verify`** in `registry.nix` were not checked
   online (the package APIs were blocked here). The installer retries one by
   one and reports bad names instead of failing.
5. 26.05 was the last nixpkgs release for **x86_64-darwin**; an Intel Mac host
   must pin `nixos-26.05`.
6. NOPASSWD sudo rules (X7) — your call.

---

## 11. Handoff: how to continue

**Conventions**
- A host is data (`hosts/<name>/default.nix`); NixOS/darwin options go in the
  host's `modules = [ ./configuration.nix ]`.
- A person is `users/<login>.nix` (never write the login anywhere else; code
  reads it as `molni.host.user`). A machine role or app group is a profile.
  The first user of a host is its *primary* user: system-level settings
  (`variables`, `system.primaryUser`, groups in configuration.nix) use theirs;
  other users get a plain account plus their own Home Manager config.
- Absolute paths inside dotfiles: write `@HOME@` (or `@USER@ @LSHARED@
  @SHARED@ @MEDIA@`) and add a `molni.templates` entry instead of a link.
- Where a package comes from, in this order: nixpkgs; else the project's
  flake (with `follows`); else build it in `pkgs/<name>.nix` from a
  `flake = false` source (also when the project's flake does not build).
  See docs/ISSUES.md, "Flake inputs vs nixpkgs".
- A new app = one registry entry (+ optional `modules/home/apps/<app>.nix`);
  system-level parts go in its `nixos` / `darwin` / `systemManager` fields.
  Install the package with the registry `pkgs` field or a Home Manager
  `programs.<x>` module whose `package` is `null` when `!molni.useNix "<app>"`.
- Linux-only config behind `molni.isLinux`, systemd units behind `molni.hasSystemd`.
- Live dotfiles via `molni.links` (relative to molnios-shared). Files Home
  Manager *generates* get a `molni.fallbackLinks` entry for the no-nix preset.
- Eval-time file reads use `variables.*` STORE paths (or `molni.src`), never
  absolute paths — keeps evaluation pure.
- Comments explain *why*. Keep modules small.

**Commands**
```bash
nix eval --raw --impure --expr 'import ./tests/unit.nix { lib = (builtins.getFlake "nixpkgs").lib; }'
tests/eval-all.sh                 # every host; add a pattern to filter
nix eval --json .#lib.hosts.example-arch     # what the installer will do
nix run .#export-fallback          # refresh fallback/ for the no-nix preset
nix flake check                    # unit tests via checks.<system>.unit
```
Installer repo:
```bash
nix run nixpkgs#bats -- tests/     # unit tests
shellcheck -x -s bash molnios.sh lib/*.sh
sudo tests/e2e.sh ../molnixos ../molnios-shared   # disposable machines only
```

---

## 12. Sources

- Nix 2.34 release notes (Rust installer beta): <https://nix.dev/manual/nix/latest/release-notes/rl-2.34>, installer: <https://github.com/NixOS/nix-installer>
- Determinate installer dropping upstream Nix: <https://determinate.systems/blog/installer-dropping-upstream/>
- nix-darwin `nix.enable` / nix-daemon removal: <https://determinate.systems/blog/nix-darwin-updates/>; `system.primaryUser`: nix-darwin PR #1341 and `modules/system/primary-user.nix`
- System Manager 1.0 (2026-01-08): <https://numtide.com/blog/system-manager-1-0/>, repo: <https://github.com/numtide/system-manager>
- Home Manager GPU on non-NixOS: <https://nix-community.github.io/home-manager/usage/gpu-non-nixos.html>
- nix-homebrew: <https://github.com/zhaofengli/nix-homebrew>
- nh: <https://github.com/nix-community/nh>
- metapac: <https://docs.rs/crate/metapac/latest>
- NixOS 26.05 release (last x86_64-darwin release): <https://discourse.nixos.org/t/nixos-26-05-released/77930>
- Alpine nix package (OpenRC): <https://gitlab.alpinelinux.org/alpine/aports/-/tree/master/community/nix>
- hyprlock PAM on non-NixOS: <https://github.com/hyprwm/hyprlock/issues/953>, Home Manager option docs
- Homebrew casks: <https://formulae.brew.sh/cask/logitech-g-hub>; Whisky archived: <https://github.com/Whisky-App/whisky>
