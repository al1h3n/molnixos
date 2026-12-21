# MolnixOS v2

One declarative MolniOS for **NixOS, macOS, Arch, Debian and Alpine** (and
their derivatives) — one flake, one folder per machine.

Install with [molnios-install](https://github.com/al1h3n/molnios-install):

```bash
git clone --depth=1 https://github.com/al1h3n/molnios-install && molnios-install/molnios.sh
```

## How it fits together

| Path | What is inside |
| :--- | :--- |
| `distro.nix` | **Only place with name, repos, defaults** (`osName`, `timeZone`, `kernel`, `ramSize`, cursor, browser, dotfiles repo). Fork = edit this file |
| `users/<login>.nix` | One person: profiles, apps, dotfiles repo. **The file name is the login** — no user name anywhere else |
| `profiles/*.nix` | Bundles: `base`, `dev`, `hyprland`, `niri`, `gaming`, `connections`, `media`, `study`... (apps + modules for any OS). Write your own: `profiles/_template.nix` |
| `hosts/<name>/default.nix` | One machine: `os`, `system`, `preset`, role `profiles`, hardware `modules`. Folder name = hostname |
| `hosts/nixOS-MolniPC/` | The NixOS desktop (`configuration.nix` = system modules) |
| `hosts/ManiacPC/` | The MacBook (was the `maconlyos` repo) |
| `hosts/example-*/` | Templates the installer copies for a new Arch/Debian/Alpine machine |
| `modules/home/registry.nix` | **Every app**: where nixpkgs works, the distro package names, services |
| `modules/home/apps/` | Home Manager config per app |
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

### Templates

Copy, rename, edit. Names starting with `_` never load.

| Want | Copy | To |
| :--- | :--- | :--- |
| New machine | `hosts/_template/` | `hosts/<hostname>/` |
| New person | `users/_template.nix` | `users/<login>.nix` |
| New bundle | `profiles/_template.nix` | `profiles/<name>.nix` |
| New app config | `modules/home/apps/_template.nix` | `modules/home/apps/<app>.nix` + entry in `registry.nix` |
| New NixOS module | `modules/nixos/_template.nix` | `modules/nixos/<kind>/<name>.nix` |
| New package from source | `pkgs/_template.nix` | `pkgs/<name>.nix` + overlay line in `lib/default.nix` |

`git add` new files: flakes see tracked files only.

### What loads, in order

1. `distro.nix` `defaults` - base values.
2. Host: `profiles` -> `hosts/<h>/default.nix`.
3. User: `profiles` -> `users/<login>.nix`. Host gets every user in `users/` unless `users = [ ... ]`.
4. Host `userOverrides.<login>` - last layer, this machine only.
5. Host `exclude` (apps) and `excludeProfiles` (bundles) cut from result.

Lists add up, attrsets merge, other values: last wins. One context per (host, user).
Then: `modules/home/registry.nix` decides nix or distro package per app -> app file in
`modules/home/apps/` loads -> dotfiles link live from `molnios-shared`.
Host `modules` (NixOS only) load once per machine.

Other dotfiles / branch / installer fork, in user, profile or host file:

```nix
dotfiles = { repo = "you/dots"; branch = "dev"; };
installer = { repo = "you/installer"; branch = "dev"; };
```
Flags `-sb` / `-ib` beat these; these beat `distro.nix`.

Same login, own file per machine (`users/al1h3n.nix` on the PC, `users/al1h3n-laptop.nix` on the laptop):

```nix
# users/al1h3n-laptop.nix
{ login = "al1h3n"; hosts = [ "nixOS-Laptop" ]; profiles = [ "base" "dev" ]; }
# hosts/nixOS-Laptop/default.nix
{ users = [ "al1h3n-laptop" ]; }
```
`login` = account name (default: file name). `hosts` = only those machines may take the file.
Two files for one login on one host is an error.

Or keep one user file and trim per host:

```nix
# hosts/nixOS-Laptop/default.nix
{
  excludeProfiles = [ "gaming" "virtualization" ];
  exclude = [ "obs" ];
  userOverrides.al1h3n.apps = [ "librewolf" ];
}
```

**Package checks.** Every app is judged by its packages, checked against nixpkgs for the host's `system` (platform, broken, unfree, removed), never by its file paths. Registry `pkgs` are checked one by one: a bad one is left out with a warning, the rest install. Registry `needs` (packages its Home Manager file or NixOS module relies on; default `pkgs.<app name>`) must all pass, else the whole app (file, module, services, links) is dropped with a warning, or the distro package is used when known.

**Apps the registry marks Linux-only** (`on = [ "linux" ]`) are skipped quietly on macOS. To try them anyway, set `tryUnsupported = true;` (or a list of app names) in the host file: the same package checks decide, so `x86_64-darwin` works too. A tried app that fails warns on every switch/update.

### Updating

CI (`.github/workflows/update-flake.yml`) bumps every flake input to newest
daily, checks every host still evaluates, commits `flake.lock`.
`molnios --update` (`ml --update` in fish/zsh; `u` runs `topgrade`, which calls it) pulls installer, this repo (with that
lock), dotfiles, wallpapers, upgrades every distro package, then switches.
NixOS `autoUpgrade` pulls + switches daily too. `topgrade` does rest
(flatpak, cargo, firmware...). `molnios -fu` = local `nix flake update`.

## Everyday commands

All of them pick the host from this machine's hostname.

```bash
nh os switch .                                   # NixOS
nh darwin switch .                               # macOS
nh home switch .                                 # Arch / Debian / Alpine (dotfiles, user packages)
nix run .#system-manager -- switch --flake . --sudo   # Arch / Debian (/etc, services)
molnios --update                                 # latest everything + apply
```

[nh](https://github.com/nix-community/nh) (`nix-tools` app; before the first
switch: `nix run .#nh --`) shows one compact build view and a package diff,
and asks for sudo itself. More: molnios-shared `documentation/nix.md`.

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

