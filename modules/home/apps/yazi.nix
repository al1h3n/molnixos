# home.nix (Home Manager)
{ config, lib, variables, molni, ... }: {
  # theme.toml uses the "noctalia" flavor, which Noctalia's yazi template writes
  # only after its first theme apply. Empty placeholder until then (yazi errors
  # on a missing flavor).
  home.activation.yaziFlavor = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    f="${config.xdg.configHome}/yazi/flavors/noctalia.yazi/flavor.toml"
    [ -e "$f" ] || { run mkdir -p "$(dirname "$f")"; run touch "$f"; }
  '';

  # Ensure yazi's opener uses ImageMagick-backed viewer for image/* types.
  # This opens all image/* in gThumb; falls back to feh for lighter usage.
  xdg.mimeApps = lib.mkIf molni.isLinux {
    enable = true;
    defaultApplications = let
      # Generate set from same MIME_MAP used above — or use wildcard approach.
      imageMimes = [
        "image/jp2" "image/jpx" "image/jpm" "image/jxl"
        "image/avif" "image/heic" "image/heif"
        "image/x-exr" "image/vnd.radiance"
        "image/vnd.adobe.photoshop" "image/x-xcf"
        "image/x-tga" "image/x-pcx" "image/vnd-ms.dds"
        "image/x-canon-cr2" "image/x-canon-cr3"
        "image/x-nikon-nef" "image/x-sony-arw"
        "image/x-adobe-dng" "image/x-fuji-raf"
        "image/x-olympus-orf" "image/x-panasonic-rw2"
        "image/x-hasselblad-3fr" "image/x-sigma-x3f"
      ];
    in
      builtins.listToAttrs (map (m: {
        name = m;
        value = "geeqie.desktop";
      }) imageMimes);
  };
  # One live link per file (yazi also writes its own files into ~/.config/yazi).
  molni.links = lib.listToAttrs (map (f: lib.nameValuePair ".config/yazi/${f}" "config/yazi/${f}") [
    "yazi.toml"
    "keymap.toml"
    "theme.toml"
  ]);
}