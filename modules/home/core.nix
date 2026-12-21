# core.nix - imported on every host, before any app module.
#
# What it does:
#   1. Basic Home Manager identity (user, home, stateVersion).
#   2. Installs the nixpkgs packages of every enabled registry app whose
#      source resolved to "nix" (the `pkgs` field in registry.nix).
#   3. Adds `molni.links`: "regular symlinks" into the live molnios-shared
#      checkout. The installer's no-nix mode creates the very same links with
#      plain `ln -s`, from the list `nix run .#export-fallback` writes.
#   4. Keeps the folders the shared scripts expect:
#      ~/.local/share/molnios/{config,scripts,images,sfx} -> molnios-shared.
#   5. Turns on Home Manager's non-NixOS support on other distros.
#   6. Prints a warning for every app that had to be skipped on this host.
#   7. `molni.templates`: files rendered per user (@HOME@, @USER@ ...), for
#      dotfiles that need an absolute path - no user name in the dotfiles repo.
#   8. Puts `molnios` (the installer/updater) on PATH.
{ config, lib, pkgs, molni, ... }:
let
  r = molni.resolved;

  # "config/kitty/kitty.conf" -> "<shared checkout>/config/kitty/kitty.conf"
  absolute = p: if lib.hasPrefix "/" p then p else "${molni.shared}/${p}";
  # ".config/x" -> "$HOME/.config/x"; absolute targets stay as they are.
  inHome = t: if lib.hasPrefix "/" t then t else "${molni.host.home}/${t}";

  # Placeholder -> value, used by molni.templates (and by the installer's
  # no-nix mode with same names).
  placeholders = {
    "@HOME@" = molni.host.home;
    "@USER@" = molni.host.user;
    "@LSHARED@" = molni.host.lshared;
    "@SHARED@" = molni.shared;
    "@MEDIA@" = molni.host.mediaPath;
  };

  # `molnios` = the installer checkout's molnios.sh, wherever it is.
  molniosCmd = pkgs.writeShellScriptBin "molnios" ''
    script=${lib.escapeShellArg "${molni.host.installerPath}/molnios.sh"}
    if [ ! -f "$script" ]; then
      echo "molnios: $script not found." >&2
      echo "  git clone https://github.com/${molni.host.installer.repo} ${molni.host.installerPath}" >&2
      exit 1
    fi
    exec ${pkgs.bash}/bin/bash "$script" "$@"
  '';
in
{
  options.molni.links = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example = { ".config/kitty/kitty.conf" = "config/kitty/kitty.conf"; };
    description = ''
      Symlinks into the molnios-shared checkout, as
      `"<target relative to $HOME>" = "<source relative to the checkout, or absolute>"`.
      They point at the live files, so edits apply without a rebuild.
    '';
  };

  options.molni.fallbackLinks = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example = { ".config/fish/config.fish" = "config/fish/config.fish"; };
    description = ''
      Extra links for the installer's no-nix mode only, same format as
      `molni.links`. For files that Home Manager normally *generates* (for
      example fish's config.fish, which sources the shared file): without
      Home Manager, the shared file is linked into place directly.
    '';
  };

  options.molni.templates = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example = { ".config/qBittorrent/qBittorrent.conf" = "config/qbittorrent.ini"; };
    description = ''
      Files rendered from a template in the dotfiles checkout, as
      `"<target relative to $HOME, or absolute>" = "<template relative to the checkout>"`.
      Placeholders: @HOME@ @USER@ @LSHARED@ @SHARED@ @MEDIA@. The result is a
      normal, writable file, re-rendered on every switch.
    '';
  };

  config = {
    home = {
      username = molni.host.user;
      homeDirectory = molni.host.home;
      stateVersion = molni.host.stateVersion;
      # File in the way -> molni-backup (host `backups`). Also standalone HM.
      backupCommand = "${molni.backup}";

      # Each package checked alone (lib/resolve.nix): one removed or
      # wrong-platform package never breaks the others.
      packages = [ molniosCmd ] ++ r.packagesFor pkgs;

      # force: v1 installer created some of these as plain symlinks.
      file = lib.mapAttrs (_: src: {
        source = config.lib.file.mkOutOfStoreSymlink (absolute src);
        force = true;
      }) config.molni.links;

      # Read by dotfiles and scripts in molnios-shared.
      sessionVariables = rec {
        MOLNIOS_DIR = molni.host.lshared; # ~/.local/share/molnios (config, scripts, images, sfx links)
        MOLNIOS_CONFIG = "${molni.shared}/config"; # the dotfiles' config/ folder
        MOLNIOS_WALLPAPERS = molni.host.mediaPath;
        NH_FLAKE = molni.host.flakePath; # `nh os|darwin|home switch` without a path
      };
    };

    molni.links =
      lib.listToAttrs (
        map (d: lib.nameValuePair ".local/share/molnios/${d}" d) [ "config" "scripts" "images" "sfx" ]
      )
      # A profile/user `links = { ... }` replaces an app's own link.
      // lib.mapAttrs (_: lib.mkForce) molni.host.links;
    molni.templates = lib.mapAttrs (_: lib.mkForce) molni.host.templates;

    # First switch from a plain NixOS install: it enables programs.dconf, but a
    # user who is already logged in keeps a session bus started with the old
    # config, which does not know ca.desrt.dconf. Home Manager's `dconf load`
    # talks to that bus and fails ("The name is not activatable"), failing the
    # whole switch. Make the bus re-read its config (new service dirs) first.
    # No session bus (nobody logged in): Home Manager starts a fresh one itself.
    home.activation.reloadSessionBus = lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && config.dconf.enable) (
      lib.hm.dag.entryBefore [ "dconfSettings" ] ''
        if [[ -v DBUS_SESSION_BUS_ADDRESS ]]; then
          run ${pkgs.dbus}/bin/dbus-send --session --print-reply --dest=org.freedesktop.DBus \
            /org/freedesktop/DBus org.freedesktop.DBus.ReloadConfig >/dev/null || true
        fi
      ''
    );

    # Render templates after Home Manager linked its files (old symlink at
    # target, from before it was template, is gone by then).
    home.activation.molniTemplates = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      molni_render() { # <template> <target>
        if [ ! -f "$1" ]; then
          warnEcho "molni: template $1 is missing, $2 not written"
          return 0
        fi
        if [[ -v DRY_RUN ]]; then
          echo "molni: would render $1 -> $2"
          return 0
        fi
        mkdir -p "$(dirname "$2")"
        [ -L "$2" ] && rm -f "$2"
        ${pkgs.gnused}/bin/sed ${
          lib.concatStringsSep " " (
            lib.mapAttrsToList (k: v: "-e ${lib.escapeShellArg "s|${k}|${lib.escape [ "|" "&" "\\" ] v}|g"}") placeholders
          )
        } "$1" > "$2.molni-tmp" && mv -f "$2.molni-tmp" "$2"
      }
      ${lib.concatStringsSep "
" (
        lib.mapAttrsToList (
          target: tpl: "molni_render ${lib.escapeShellArg (absolute tpl)} ${lib.escapeShellArg (inHome target)}"
        ) config.molni.templates
      )}
    '';

    # Other distros: sets XDG_DATA_DIRS, and links GPU drivers for nix apps
    # (run the printed `non-nixos-gpu-setup` command once, as root).
    targets.genericLinux.enable = lib.elem molni.os [ "arch" "debian" "alpine" ];
    # Its driver links are made by a systemd-tmpfiles rule; Alpine runs OpenRC.
    targets.genericLinux.gpu.enable = lib.mkIf (molni.os == "alpine") false;

    # Apps this OS never has (Hyprland on macOS...) are skipped quietly:
    # profile shared by all machines would otherwise warn on every switch.
    warnings =
      map (s: "molni: app '${s.name}' skipped - ${s.reason}.") (lib.filter (s: !s.unsupported) r.skipped)
      ++ map (d: "molni: app '${d.name}': package '${d.pkg}' left out - not available for ${molni.host.system}.") r.dropped;

    # Machine-readable summary for scripts (`molnios status`, the menu ...).
    xdg.configFile."molnios/host.json".text = builtins.toJSON {
      inherit (molni.host) hostname os preset;
      inherit (r) source native services;
      inherit (r) skipped dropped;
    };
  };
}
