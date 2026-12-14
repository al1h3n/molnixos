# Only toolchains that something on the running system actually calls.
# Compilers and build tools live in ~/.config/shells/*.nix instead - see
# home/dots/shells.nix.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # Hard dependency of two shared scripts that run from compositor keybinds
    # (a dev shell cannot cover them): config/hyprland/hypr3d-scenes.py and
    # brightness.sh's ICC profile reader. shazam.sh and the niri menu use jq now.
    python3

    # The shell `ag` helper runs `bunx --bun skills`. agent-skills-sync carries
    # its own Bun in runtimeInputs; OpenCode installs plugins in-process.
    bun

    # Removed, no caller on this machine (no ~/.cargo, ~/go, ~/.local/share/pipx,
    # and no Cargo.toml/go.mod/CMakeLists.txt/Makefile anywhere in $HOME):
    #   gnumake gcc -> shells/cpp.nix (stdenv provides both)
    #   cargo       -> shells/rust.nix (it also dragged in a rustc it never exposed)
    #   pipx        -> shells/python.nix (uv, with real per-project venvs)
  ];
}
