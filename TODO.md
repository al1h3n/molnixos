### Loop tasks
1. Update `rev` and `hash` in `modules/nixos/desktop/*-theme.nix` (scripts provided).
2. Update `hyprglass` branch in `flake.nix`.
3. After `nix flake update hypr3d`: `nix build .#checks.x86_64-linux.hypr3d-sampling`;
   if a patch stops applying, rebase it (see docs/ISSUES.md, "Hypr3D patches").
