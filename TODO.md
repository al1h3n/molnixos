### Loop
1. Bump `rev` + `hash` in `modules/nixos/desktop/*-theme.nix` (scripts inside).
2. Bump `hyprglass` branch in `flake.nix` with Hyprland release.
3. After `hypr3d` lock bump: `nix build .#checks.x86_64-linux.hypr3d-sampling`. Patch fails -> rebase it (`diff -ruN a b`).

### Open
- Remove `L_PATH` / `SHARED_PATH` / `SHARED_MEDIA_PATH` aliases (`modules/home/core.nix`) after 2027-06.
- `icons-src.nix`: pin `fetchTarball` (rev + hash) before enabling `icons-custom`.
- sudo NOPASSWD on `nvim` / `systemctl` / `ln` = root shell. Decide.
