# mac-apps.nix - macOS GUI/CLI apps from nixpkgs (was maconlyos/home/packages.nix).
# Linux hosts use desktop-apps.nix instead.
{ pkgs, ... }: {
  home.packages = with pkgs; [
    # Multimedia
    mpv ffmpeg-headless imagemagick_light cava
    # songrec: Linux-only in nixpkgs. macOS has Shazam in Control Center.
    # Studying
    (anki.withAddons (with ankiAddons; [ passfail2 anki-connect ]))
    # Social
    vesktop _64gram
    # Notes (Obsidian: registry app "notes")
    notion-app
  ];
}
