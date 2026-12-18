### Loop
1. Bump `rev` + `hash` in `modules/nixos/desktop/*-theme.nix` (scripts inside).
2. Bump `hyprglass` branch in `flake.nix` with Hyprland release.
3. After `hypr3d` lock bump: `nix build --no-link .#checks.x86_64-linux.hypr3d-sampling`. Patch fails -> rebase it (`diff -ruN a b`).

### Open