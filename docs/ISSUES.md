# Issues that needed manual changes (December 2026 audit)

Each section is written so it can be pasted into a GitHub issue as it is:
title, repository, status, what happened, and what to change and how.
"Fixed" means fixed on branch `claude/audit-dec-2026` of the named repository.

---

## 1. hardware-configuration.nix has to be copied and staged by hand

- **Repository:** molnios-install (+ molnixos)
- **Status:** Fixed

**What happened.** `hosts/MolniPC/configuration.nix` imports
`./hardware-configuration.nix`, but the file is per machine and was never in
the repository. Flakes only see files that git knows about, so every fresh
checkout failed with `path '.../hardware-configuration.nix' does not exist`
until the file was copied from `/etc/nixos` and `git add`-ed by hand. The v1
installer on `main` did this (copy, `git add -f`, local commit,
`--assume-unchanged`); the v2 installer only did it for *new* hosts.

**What to change and how.**
1. Installer: a `hardware_ensure <flake> <host>` step that runs on every NixOS
   run, for new and existing hosts. It copies
   `/etc/nixos/hardware-configuration.nix` (or runs
   `nixos-generate-config --show-hardware-config` when that file is missing)
   into `hosts/<host>/`, and stages it with `git add -f`. Do not commit it: a
   local commit makes `git pull --ff-only` fail on the next update and can
   push machine data. If the two files differ, warn and keep the host's copy.
2. molnixos: ignore `hosts/*/hardware-configuration.nix` in `.gitignore`, and
   make the import throw a readable message with the two manual commands when
   the file is missing (`builtins.pathExists` + `throw`).
3. Tests: bats cases for copy + stage, keep + warn, and `--dry-run`.

---

## 2. Evaluation warnings on nixos-27.05

- **Repository:** molnixos
- **Status:** Fixed

**What happened.** `nixos-rebuild` printed:
```
evaluation warning: 'nvtopPackages.nvidia' has been replaced by 'nvtop', which supports all GPU families
evaluation warning: `services.pipewire.jack.enable` is deprecated, because it introduces global impurity via `LD_LIBRARY_PATH`. ...
```
Evaluating the modules MolniPC does not import found more: X11 libraries
renamed (`libX11` -> `libx11`, `xorg.*` scope deprecated), `swww` -> `awww`,
`vaapiVdpau` (now a throw), `services.resolved.{dnssec,dnsovertls,domains,fallbackDns}`
moved to `services.resolved.settings.Resolve.*`, `boot.initrd.systemd.enable`
removed (an assertion error: the scripted initrd is gone), and
`hardware.nvidia.prime.offload.auto`, which never existed.

**What to change and how.**
- `nvtopPackages.<vendor>` -> `nvtop`, once in `modules/nixos/hardware/default.nix`.
- Delete `services.pipewire.jack.enable`. A JACK-only program can run with
  `nix shell nixpkgs#pipewire.jack -c pw-jack <app>`.
- Rename the X11 libraries in `executables.nix` and `pkgs/sxwm.nix`.
- `boot-theme.nix`: delete `boot.initrd.systemd.enable`.
- `dns-encryption.nix`: use `services.resolved.settings.Resolve.{DNSSEC,DNSOverTLS,Domains,FallbackDNS}`.
- `nvidia-intel.nix`: `offload.enableOffloadCmd = true` instead of `offload.auto`.
- Keep this from coming back: evaluate every optional module once per
  nixpkgs bump (a throwaway host that imports them all, see the audit commit).

---

## 3. Noctalia makes the dotfiles checkout dirty

- **Repository:** molnios-shared
- **Status:** Fixed for kitty and yazi; the cause stays

**What happened.** `git status` in `/etc/nixos/shared` showed changes nobody
typed: `include themes/noctalia.conf` appended to `config/kitty/kitty.conf`
and `dark/light = "noctalia"` in `config/yazi/theme.toml`. Noctalia's kitty
and yazi templates add these lines when they are missing, and both files are
live symlinks into the checkout. A dirty checkout can block
`git pull --ff-only` in `molnios --update`.

**What to change and how.**
- Commit exactly the lines Noctalia looks for: `include themes/noctalia.conf`
  (relative paths resolve against `~/.config/kitty`) in place of
  `include ~/.config/kitty/themes/noctalia.conf`, and the two flavor lines.
- When enabling another Noctalia template, check `git status` in the shared
  checkout afterwards and commit what it adds.

---

## 4. The CachyOS kernel compiles locally on every update

- **Repository:** molnixos
- **Status:** Fixed

**What happened.** `nix-cachyos-kernel` moved its binary cache to
`https://cache.lantian.pub/lantian` with a new key. `updates.nix` still had the
old key and the old substituter was commented out, so every kernel bump was
built from source. A flake input's own `nixConfig` never applies to the flake
that uses it.

**What to change and how.** In `nix.settings`, add the substituter
`https://cache.lantian.pub/lantian` and the key
`lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=` (from the input's
`docs/binary-cache.md` and `flake.nix`). Rebuild once *before* changing the
kernel, so the new cache is already active. Keep `overlays.pinned` and do not
make the input follow our nixpkgs, or the cached kernel no longer matches.

---

## 5. Hypr3D patches need a rebase after upstream changes

- **Repository:** molnixos
- **Status:** Fixed (re-enabled on upstream 1e9559c)

**What happened.** Hypr3D was disabled on 2026-10-31. Upstream changed later
the same day. The untextured-materials patch still applied (with fuzz); the
texture-filtering patch failed in `PlayerModel.cpp` because upstream added a
`glUniform1f(m_uLight, ...)` call in the draw loop. Neither fix is upstream.
The regression test (`pkgs/test-hypr3d-sampling.nix`) built the *unpatched*
source and was not wired anywhere, so it could not catch this.

**What to change and how.**
- Rebase both patches on the current upstream commit and regenerate them with
  `diff -ruN a b` (zero fuzz).
- The test now reuses `hypr3d.src` and `hypr3d.patches`, renders the two
  fixtures headless with Mesa llvmpipe, and is `checks.x86_64-linux.hypr3d-sampling`.
- After `nix flake update hypr3d`, run that check. If it fails to apply a
  patch, apply the rejected hunk by hand in a copy of the source and
  regenerate the patch the same way.
- Consider sending both fixes upstream (samine825/Hypr3D); then delete them here.

---

## 6. Setrixtui was disabled "until repo fix"

- **Repository:** molnixos
- **Status:** Fixed

**What happened.** The project's flake builds through naersk, rust-overlay
and fenix, pinned to nixpkgs master. With our nixpkgs followed, that chain
broke more than once (the game itself had no problem).

**What to change and how.** Do not use its flake. Take the source with
`flake = false` and build it with nixpkgs' Rust in `pkgs/setrixtui.nix`
(`rustPlatform.buildRustPackage`, `cargoLock.lockFile` from the source,
version read from `Cargo.toml`); it needs rustc >= 1.90 for edition 2024
(27.05 ships 1.100). The package joins the `fun` group through the overlay.
Checked: v0.4.2 builds with nixpkgs rustc 1.100 and runs (`setrixtui --version`) on nixos-27.05 (a349d4b).

---

## 7. The daily auto-upgrade leaves flake.lock modified

- **Repository:** molnixos
- **Status:** Open

**What happened.** `system.autoUpgrade` runs `nix flake update` as root in
`/etc/nixos/molnixos` every day, so the checkout always has a modified
`flake.lock`. That is the same "dirty tree" problem as issue 3, and the lock
on the machine drifts from the one in git.

**What to change and how.** Pick one:
1. A weekly GitHub Actions job runs `nix flake update` + `tests/eval-all.sh`
   and opens a pull request; the machine then only pulls (`autoUpgrade`
   without the `preStart` update).
2. Keep the local update but pass `--no-write-lock-file`-style behaviour: run
   `nixos-rebuild` with `--recreate-lock-file` replaced by
   `nix flake update --output-lock-file /var/lib/molnios/flake.lock` and build
   with `--reference-lock-file`, so the checkout stays clean.

---

## 8. Passwordless root through sudo rules

- **Repository:** molnixos
- **Status:** Open - your decision (PLAN.md X7)

`modules/nixos/system/sudo.nix` gives wheel NOPASSWD on `nvim`, `systemctl`
and `ln`. `sudo nvim` -> `:!sh` is a root shell without a password, and
`sudo ln -sf` can replace any system file. Keep NOPASSWD only for `reboot`,
`poweroff` and `nixos-rebuild`; use `sudoedit` (`SUDO_EDITOR=nvim`) for
editing root files. The duplicate `nixos-rebuild`, `nix-channel` and
`home-manager` entries were removed (no channels, no home-manager binary).

---

## 9. anifetch prints "trace: ... (all files in directory)" on every evaluation

- **Repository:** upstream Notenlish/anifetch
- **Status:** Open (upstream)

`nix/package.nix` line 13 wraps its source in `lib.fileset.trace`, which is
a debugging helper. Suggested upstream issue text: "`fs.trace sourceFiles`
in nix/package.nix prints the whole file set on every evaluation of any
flake that uses anifetch. Please drop `fs.trace` (keep `fs.toSource`)."

---

## 10. OBS is rebuilt locally after every nixpkgs bump

- **Repository:** molnixos
- **Status:** Open (optional)

`obs.nix` overrides `cudaSupport = true` and `ffmpeg = ffmpeg-full`, so the
derivation differs from Hydra's and is compiled locally. `cudaSupport` only
adds the driver runpath that NVENC needs (NixOS wiki recommends it); the
`ffmpeg-full` override is not needed for NVENC recording. Dropping it alone
does not restore the cache hit. If the build time matters, test OBS's NVENC
with the stock package plus `LD_LIBRARY_PATH=/run/opengl-driver/lib`.

---

## 11. Waypaper still uses swww option names

- **Repository:** molnixos
- **Status:** Open - needs a check on the machine

`modules/home/apps/waypaper.nix` writes `swww_transition_type` and
`swww_transition_fps`, but the backend is now `awww` (swww was renamed). Open
waypaper, change a transition setting in its GUI, and compare the key names it
writes to `~/.config/waypaper/config.ini`; then use those names here.

---

## 12. Smaller fixes made during the audit

| Repository | File | Problem | Change |
|---|---|---|---|
| molnios-install | `lib/apply.sh` | First macOS switch ran `nix ... run_cmd` (left over from a rename) | `nix ... run` |
| molnios-install | `deprecated/` | 2000 lines of the v1 installer | Removed (git history keeps it) |
| molnios-shared | `config/swaync/swaync.json` | Bluetooth toggle called TLP's `bluetooth`; status script was empty | `bluetoothctl power on/off`, real status script |
| molnios-shared | `config/swaync/swaync.json` | `pkexec powerprofilesctl` asked for a password for nothing; `[[` under `sh` | No pkexec; POSIX `[ ]` |
| molnios-shared | `scripts/record.sh` | Unquoted slurp geometry broke region recording | Quoted arguments |
| molnios-shared | `scripts/disk-mounter.sh` | Elevated to root, then mounted as the user | `udisksctl`, or `sudo mount` with uid/gid |
| molnios-shared | `scripts/notify/beeper.sh` | Shebang after the banner; `paplay --volume=50` is about 0 % | Shebang first; `pw-play` |
| molnios-shared | `scripts/shazam.sh`, niri menu | `pactl`/`parec` + `python3 -c` | `pw-record` + `jq` |
| molnixos | `modules/nixos/hardware/amd.nix` | AMDGPU-PRO and AMDVLK were removed from nixpkgs | Mesa + `hardware.amdgpu.*` |
| molnixos | `hosts/MolniPC/configuration.nix` | Packages NixOS or the base profile already install | Removed from systemPackages |

---

## Flake inputs vs nixpkgs (checked against nixos-27.05 a349d4b)

Rule, in this order:
1. **nixpkgs** - when nixpkgs has the package (binary cache, same toolchain
   as everything else, no extra input).
2. **The project's flake** - only when nixpkgs has nothing, or the flake adds
   something nixpkgs cannot (a Home Manager module, a patched fork). Make its
   `nixpkgs` (and nested `nixpkgs`) follow ours.
3. **Build it ourselves** - when neither exists, or the project's flake does
   not build on current NixOS: take the source as `flake = false`, write
   `pkgs/<name>.nix` with nixpkgs' builders (`rustPlatform.buildRustPackage`,
   `buildGoModule`, `stdenv.mkDerivation`, `mkHyprlandPlugin`...) and add it to
   the overlay in `lib/default.nix`. Examples: `tuilet`, `setrixtui`,
   `hyprglass`, `hypr3d`, `librepods-noctalia`, `sxwm`.

| Input | In nixpkgs? | Decision |
|---|---|---|
| antigravity-nix | Yes: `antigravity-hub` 2.38.0 is Antigravity 2 (same Google `antigravity-hub` download; `-ide`/`-cli` are the other products) | **Switched to nixpkgs**, input removed. Trade-off: one release behind the flake, and no bundled Chrome wrapper for the agent's browser tool |
| walker, yofi (new) | Yes: walker 2.17.2 + elephant 2.22.0, yofi 0.2.2, with Home Manager modules | nixpkgs, no flake |
| spicetify | `spicetify-cli` only | Keep the flake: the declarative module (extensions, snippets) exists only there |
| librepods-noctalia | Upstream `librepods` only | Keep: Noctalia's AirPods plugin needs the patched fork |
| hyprglass, hypr3d | No | Keep (built locally against `pkgs.hyprland`) |
| setrixtui | No | **Built ourselves** (`pkgs/setrixtui.nix`, level 3): its flake (naersk + rust-overlay + fenix on nixpkgs master) is what kept breaking |
| yt-x, anifetch, ie-r, snappy-switcher, horizon, minegrub, lazyvim, apple-fonts, sweeper | No | Keep the flake (or source input) |
| tuilet | No | Built ourselves (`pkgs/tuilet.nix`) |
| nix-cachyos-kernel | No | Keep, own nixpkgs on purpose (binary-cache hits) |

---

## Environment variable names

| Old | New | Value |
|---|---|---|
| `L_PATH` | `MOLNIOS_DIR` | `~/.local/share/molnios` (config, scripts, images, sfx links) |
| `SHARED_PATH` | `MOLNIOS_CONFIG` | the dotfiles' `config/` folder |
| `SHARED_MEDIA_PATH` | `MOLNIOS_WALLPAPERS` | `~/.local/share/molnios/molnios-media/wallpapers` |
| `__VERSION`, `__STATE` | removed | never read; use `nixos-version` |

All three are set once, in `modules/home/core.nix` (they were also set in the
MolniPC and ManiacPC host files). The old names stay exported as aliases until
2027-06, so open sessions and personal scripts keep working; then delete the
three alias lines in `core.nix`. molnios-shared uses only the new names; the
scripts that had a fallback for running without Home Manager keep it
(`${MOLNIOS_DIR:-$HOME/.local/share/molnios}`).

---

## Scripts nothing references (molnios-shared)

Kept, because they may be run by hand, but nothing in the configs, other
scripts or nix modules calls them. Delete the ones you no longer use:
`scripts/colors/matugen-template-colors.sh`, `scripts/debug/obashfuscator.sh`,
`scripts/debug/test-fonts.sh`, `scripts/lock/playr.sh`,
`scripts/menu/test-defaults.sh`, `scripts/menu/test-yad.sh`,
`scripts/monitor/tlp-status.sh`, `scripts/radio/test-radio.sh`,
`scripts/rofi/gta_sa.sh`, `scripts/switcher/niri-cycle.sh`, `scripts/wifi.sh`,
`scripts/disk-mounter.sh` (standalone tool, listed in the installer README).
