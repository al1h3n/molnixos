# MolnixOS v2

One declarative MolniOS for **NixOS, macOS, Arch, Debian and Alpine** (and
their derivatives) — one flake, one folder per machine.

Install with [molnios-install](https://github.com/al1h3n/molnios-install):

```bash
git clone --depth=1 https://github.com/al1h3n/molnios-install && molnios-install/molnios.sh
```

The full design, the bugs fixed from v1 and the roadmap are in
**[docs/PLAN.md](docs/PLAN.md)**.

## How it fits together

| Path | What is inside |
| :--- | :--- |
| `users/<login>.nix` | One person: profiles, apps, dotfiles repo. **The file name is the login** — no user name anywhere else |
| `profiles/*.nix` | Bundles: `base`, `dev`, `hyprland`, `niri`, `gaming`, `connections`, `media`, `study`... (apps + modules for any OS). Write your own: `profiles/_example.nix` |
| `hosts/<name>/default.nix` | One machine: `os`, `system`, `preset`, role `profiles`, hardware `modules` |
| `hosts/MolniPC/` | The NixOS desktop (`configuration.nix` = system modules) |
| `hosts/ManiacPC/` | The MacBook (was the `maconlyos` repo) |
| `hosts/example-*/` | Templates the installer copies for a new Arch/Debian/Alpine machine |
| `modules/home/registry.nix` | **Every app**: where nixpkgs works, the distro package names, services |
| `modules/home/apps/` | Home Manager config per app (was `home/dots/`) |
| `modules/home/core.nix` | `molni.links` (live symlinks into molnios-shared) and shared setup |
| `modules/nixos/` | NixOS: `system/`, `hardware/`, `desktop/` (was `system/`, `hardware/`, `pkgs/`) |
| `modules/darwin/` | macOS (nix-darwin) |
| `modules/system-manager/` | `/etc` + systemd on Arch/Debian ([system-manager](https://github.com/numtide/system-manager)) |
| `pkgs/` | Packages built from source (was `build/`) |
| `lib/` | Turns hosts into configurations; `resolve.nix` decides nix vs. distro per app |
| `fallback/` | Generated package lists + links for the no-nix preset (`nix run .#export-fallback`) |
| `tests/` | Unit tests, evaluation of every host, native-name checker |

### Presets

| Preset | Meaning |
| :--- | :--- |
| `nix` (default) | nixpkgs wherever it works; the distro package manager only where nix cannot (screen lockers, login shells, drivers, system daemons) |
| `hybrid` | Also GUI apps from the distro (smaller `/nix`, distro GPU stack) |
| `native` | No nix: distro packages + plain symlinks from `fallback/` |

Force one app: `sources = { kitty = "native"; };` in a host, user or profile.

### Users and profiles

```nix
# users/<your login>.nix
{
  profiles = [ "base" "dev" "gaming" ./my-profile.nix ];
  apps = [ "librewolf" ];
  dotfiles = { repo = "you/your-dotfiles"; };          # optional
  links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; };  # optional
}
```
A profile can add `homeModules`, `nixosModules`, `darwinModules` and
`systemModules` (Arch/Debian) — your own Nix modules for each kind of system.

### Updating

`molnios --update` (or `u` in fish/zsh) updates **everything** to the latest
version: the installer, this repo, your dotfiles, wallpapers, all flake inputs,
every distro package (pacman + AUR / apt / apk / Homebrew), then switches.
`topgrade` updates the rest (flatpak, cargo, firmware...). Every install also
takes the latest flake inputs; `--locked` keeps `flake.lock` as it is.

## Everyday commands

All of them pick the host from this machine's hostname.

```bash
sudo nixos-rebuild switch --flake .              # NixOS
sudo darwin-rebuild switch --flake .             # macOS
nix run .#home-manager -- switch --flake .       # Arch / Debian / Alpine (dotfiles, user packages)
nix run .#system-manager -- switch --flake . --sudo   # Arch / Debian (/etc, services)
molnios --update                                 # latest everything + apply
```

Or `nh os switch .`, `nh darwin switch .`, `nh home switch .` ([nh](https://github.com/nix-community/nh) is in the `nix-tools` app).

### ➡️ Where files are

| What | Where |
| :--- | :--- |
| This flake | `~/.local/share/molnios/molnixos` (NixOS: `/etc/nixos/molnixos`) |
| Shared dotfiles (molnios-shared) | `~/.local/share/molnios/shared` (NixOS: `/etc/nixos/shared`) |
| Links the scripts use | `~/.local/share/molnios/{config,scripts,images,sfx}` |
| Wallpapers | `~/.local/share/molnios/molnios-media/wallpapers` |

Dotfiles are **live symlinks**: edit a file in molnios-shared and it applies
without a rebuild. Files that nix reads while evaluating (hosts list, rofi
theme...) come from the `molnios-shared` flake input: `nix flake update molnios-shared`.

### ❗ New files must be tracked by git

Flakes only see files git knows about:
```
git add .
```

## Tests

```bash
tests/eval-all.sh                  # evaluate every host (nothing is built)
nix flake check                    # resolver unit tests
tests/verify-native.sh             # check distro package names online
```

## 🪄 FAQ

#### ↔️ How to switch from one polkit agent to another?
`hyprpolkitagent` -> `polkit-gnome`: remove `"polkit-hypr"` from the host's
`apps`, and import `modules/nixos/system/packages/polkit-gnome.nix` in
`modules/nixos/system/polkit.nix`. With Noctalia's polkit, use neither.

#### How to launch lazyspotify? (ONLY WITH SPOTIFY PREMIUM)
Follow [these](https://github.com/dubeyKartikay/lazyspotify#configuration) instructions.

#### I can't open executables.
1. Run this command to check your dependencies: `ldd ./APP | grep "not found"`
2. In `modules/nixos/system/executables.nix`, add libraries to `nix-ld`

#### Enabling custom Proton in Steam.
1. Install Proton-CachyOS in `ProtonPlus`.
2. Steam → Settings → Compatibility → Enable Steam Play for all other titles → select Proton-CachyOS from the dropdown.<br>
Pay attention that most of the games might not even launch.

#### API key limit
1. Create a [token](https://github.com/settings/personal-access-tokens) with default settings.
2. Create file `~/.config/nix/nix.conf`
3. Add `access-tokens = TOKEN`

#### libvirtd.service error
```bash
sudo rm -f /var/lib/libvirt/secrets/secrets-encryption-key
```

#### Dependencies check
If you want to see which packages depend on others, run for example
```bash
nix why-depends --all /run/current-system "nixpkgs#google-chrome"
nix why-depends --all /run/current-system "nixpkgs#electron"
```

#### Tailscale: can't login
Turn off WARP: `warp-cli disconnect`

#### Updating lock files
```bash
nix flake update
```

#### Hypr3D render test
`nix build .#checks.x86_64-linux.hypr3d-sampling` renders two tiny glTF scenes
headless and fails when an upstream Hypr3D change breaks `pkgs/hypr3d-*.patch`.

#### hardware-configuration.nix is missing
`molnios` copies `/etc/nixos/hardware-configuration.nix` into `hosts/<host>/`
and stages it (`git add -f`), never commits it. By hand:
```bash
cp /etc/nixos/hardware-configuration.nix hosts/$(hostname)/
git add -f hosts/$(hostname)/hardware-configuration.nix
```

#### Warning: can't download asset from repo.
Just install WARP, you have 2 methods.

WARP isn't installed yet.
```
NIXPKGS_ALLOW_UNFREE=1 nix-shell -p cloudflare-warp --run "sudo warp-svc &"

# Use this if you're opening warp first time.
NIXPKGS_ALLOW_UNFREE=1 nix-shell -p cloudflare-warp --run "warp-cli registration new && warp-cli connect"

NIXPKGS_ALLOW_UNFREE=1 nix-shell -p cloudflare-warp
warp-cli status # If it's healthy, you're great!
```

WARP installed in nixOS - `services.cloudflare-warp.enable = true;`.
```
warp-cli connect/disconnect
```

