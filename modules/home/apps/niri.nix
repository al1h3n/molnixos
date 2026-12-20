{ variables, pkgs, config, lib, molni, ... }:
let
  niriConfigDir = "${config.xdg.configHome}/niri";
in {
  home.packages = [ pkgs.nirimod ]
    ++ lib.optionals (molni.useNix "niri" && !molni.isNixos) [ pkgs.niri pkgs.xwayland-satellite ];

  # niri/nirimod edit modules at runtime: no read-only store link.
  # forceLinks: link to live checkout; else own copy, seeded once.
  # No-nix mode: no activation script. forceLinks: whole dir linked; else config.kdl only.
  molni.fallbackLinks =
    if molni.host.forceLinks then { ".config/niri" = "config/niri"; }
    else { ".config/niri/config.kdl" = "config/niri/niri.kdl"; };

  home.activation.niriConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    if molni.host.forceLinks then molni.forceLink variables.niri niriConfigDir else ''
      target=${lib.escapeShellArg niriConfigDir}
      source=${lib.escapeShellArg variables.niri}
      if [ -L "$target" ]; then
        case "$(readlink -f "$target")" in
          /nix/store/*|"$source") run rm "$target" ;;
        esac
      fi
      if [ ! -e "$target" ]; then
        run mkdir -p "$target"
        run cp -R "$source"/. "$target"/
      fi
    ''
  );
}
