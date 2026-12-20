# multimedia.nix - extras for the "multimedia" app (packages: registry.nix).
{ pkgs, ... }:
{
  # font-manager ships a second launcher, Font Viewer. Hidden from menus; it
  # still opens font files (double-click) unless you pick font-manager for them.
  xdg.desktopEntries."com.github.FontManager.FontViewer" = {
    name = "Font Viewer";
    exec = "${pkgs.font-manager}/libexec/font-manager/font-viewer %u";
    icon = "com.github.FontManager.FontManager";
    noDisplay = true;
    mimeType = [
      "font/ttf" "font/ttc" "font/otf" "font/sfnt"
      "application/x-font-ttf" "application/x-font-otf" "application/vnd.ms-opentype"
    ];
  };
}
