# _template - package built from source (pkgs/<name>.nix).
# `src` is a flake input with `flake = false`. Wire it up in lib/default.nix
# overlays:  myapp = final.callPackage ../pkgs/myapp.nix { src = inputs.myapp; };
# Use `finalAttrs` (not `rec`) so overrides stay consistent.
{ lib, rustPlatform, src }:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "myapp";
  version = "unstable";
  inherit src;

  cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";

  meta = {
    description = "What it does";
    license = lib.licenses.mit;
    mainProgram = "myapp";
  };
})
