# Per-language nix-shell templates.
#
#   nix-shell ~/.config/shells/rust.nix     # one-off
#   cp ~/.config/shells/rust.nix shell.nix  # per-project
#
# Whole directory is one out-of-store symlink rather than file-per-entry,
# so adding language is dropping .nix into shared repo - no rebuild.
{ config, variables, ... }: {
  molni.links.".config/shells" = "config/shells";
}
