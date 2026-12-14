{ variables, pkgs, config, lib, molni, ... }:
let
  niriConfigDir = "${config.xdg.configHome}/niri";
in {
  home.packages = [ pkgs.nirimod ]
    ++ lib.optionals (molni.useNix "niri" && !molni.isNixos) [ pkgs.niri pkgs.xwayland-satellite ];

  # Niri and nirimod edit config modules at runtime, so they cannot live in
  # Home Manager-managed symlink. Seed user-owned copy only when needed.
  # No-nix mode: no activation script, so link shared config read-only.
  molni.fallbackLinks.".config/niri/config.kdl" = "config/niri/niri.kdl";

  home.activation.niriConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    target=${lib.escapeShellArg niriConfigDir}
    source=${lib.escapeShellArg variables.niri}

    if [ -L "$target" ]; then
      case "$(readlink -f "$target")" in
        /nix/store/*|/etc/nixos/shared/*) rm "$target" ;;
      esac
    fi

    if [ ! -e "$target" ]; then
      mkdir -p "$target"
      cp -R "$source"/. "$target"/
    fi
  '';
}
