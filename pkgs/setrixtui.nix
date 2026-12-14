# Setrixtui - falling-sand Tetris in the terminal (github:Mjoyufull/Setrixtui).
#
# Built here with nixpkgs' own Rust toolchain instead of the project's flake:
# that flake goes through naersk + rust-overlay (+ fenix) on nixpkgs master,
# three extra inputs that broke the build on their own schedule. This needs
# only rustc >= 1.90 (edition 2024) and the crate's Cargo.lock.
# Update: `nix flake update setrixtui`.
{ lib, rustPlatform, src }:
let
  cargo = lib.importTOML "${src}/Cargo.toml";
in
rustPlatform.buildRustPackage {
  pname = "setrixtui";
  inherit (cargo.package) version;
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  meta = {
    description = cargo.package.description;
    homepage = "https://github.com/Mjoyufull/Setrixtui";
    license = lib.licenses.gpl3Plus;
    mainProgram = "setrixtui";
    platforms = lib.platforms.unix;
  };
}
