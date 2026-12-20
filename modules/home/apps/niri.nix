{ variables, pkgs, config, lib, molni, ... }:
let
  niriConfigDir = "${config.xdg.configHome}/niri";
in {
  home.packages = [ pkgs.nirimod ]
    ++ lib.optionals (molni.useNix "niri" && !molni.isNixos) [ pkgs.niri pkgs.xwayland-satellite ];

  # niri/nirimod edit modules at runtime: no read-only store link.
  # forceLinks: link to live checkout; else own copy, seeded once.
  # No-nix mode: no activation script, whole dir linked (includes are relative).
  molni.fallbackLinks.".config/niri" = "config/niri";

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
      # Copies made before config.kdl existed (NIRI_CONFIG points at it).
      if [ ! -e "$target/config.kdl" ]; then run cp "$source/config.kdl" "$target/"; fi
    ''
  );
}
