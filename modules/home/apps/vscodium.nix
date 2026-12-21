# VSCodium: settings + keybindings from molnios-shared, Noctalia theme.
#
# Settings: config/vscode/{user-settings,keybinds}.json copied to User/ on
# switch, only when the repo file changed since the last import (copies:
# VSCodium and the theme sync write settings.json). UI edits stay until the
# repo file changes; then the edited file goes to <name>.bak first.
# forceLinks = true: symlinks to the repo files instead.
#
# Theme: Noctalia's "vscode" template writes only the colour file; the
# package.json below makes it an extension. VSCodium >= 1.74 reads
# extensions.json instead of scanning, so onChange deletes it and
# `codium --list-extensions` rebuilds it (as Home Manager's programs.vscode
# does). Then Ctrl+K Ctrl+T -> "Noctalia".
# Live colours: the theme JSON is read once at load, settings.json is watched.
# While Noctalia is the theme, its colours are mirrored into
# workbench.colorCustomizations; another theme removes them.
#
# Extensions: declared below + molni.lsp.extensions (apps/lsp), linked by Home
# Manager; Marketplace installs still work. LSP binaries (molni.lsp.packages)
# are on the codium wrapper's PATH only, not in the terminal.
{ pkgs, lib, config, molni, ... }:
let
  codium = if molni.useNix "vscodium" then "${pkgs.vscodium}/bin/codium" else "codium";
  lsp = config.molni.lsp or { packages = [ ]; extensions = [ ]; };
  extensions = lsp.extensions ++ (with pkgs.vscode-extensions; [ pkief.material-icon-theme jdinhlife.gruvbox ]);

  # Wrapper: .desktop runs `codium` by name, so launchers get it too. Suffix:
  # tools of a project shell (`codium .` from `ns rust`) win.
  wrap = molni.useNix "vscodium" && pkgs.stdenv.hostPlatform.isLinux && lsp.packages != [ ];
  wrapped = pkgs.symlinkJoin {
    name = "vscodium-${pkgs.vscodium.version}";
    inherit (pkgs.vscodium) pname version meta;
    paths = [ pkgs.vscodium ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/codium --suffix PATH : ${lib.makeBinPath lsp.packages}";
  };
  userDir =
    if molni.isDarwin
    then "${config.home.homeDirectory}/Library/Application Support/VSCodium/User"
    else "${config.xdg.configHome}/VSCodium/User";
  extRoot = ".vscode-oss/extensions";
  extDir = "${extRoot}/noctalia.noctaliatheme-0.0.5-universal";

  themeFile = "${config.home.homeDirectory}/${extDir}/themes/NoctaliaTheme-color-theme.json";
  settingsFile = "${userDir}/settings.json";
  shared = "${molni.shared}/config/vscode";
  stateDir = "${config.xdg.stateHome}/molnios/vscodium";

  # settings.json is JSONC (comments allowed): jq and json.load refuse it, so
  # the colour block is spliced in as text and every comment survives.
  syncScript = pkgs.writers.writePython3Bin "vscodium-noctalia-sync" {
    flakeIgnore = [ "E501" ]; # store/home paths are long
  } ''
    import json

    THEME = "${themeFile}"
    SETTINGS = "${settingsFile}"
    KEY = '"workbench.colorCustomizations"'
    ACTIVE = '"workbench.colorTheme": "Noctalia"'


    def block_span(text):
        # (start, end) of the KEY entry; brace depth, so nested objects
        # do not end it early.
        start = text.find(KEY)
        if start == -1:
            return None
        depth = 0
        for i in range(text.index("{", start), len(text)):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    return start, i + 1
        return None


    try:
        with open(SETTINGS) as fh:
            text = fh.read()
    except OSError:
        text = "{\n}\n"
    span = block_span(text)

    if ACTIVE not in text:
        if span is None:
            raise SystemExit(0)
        # Drop the whole entry: its line, and the comma next to it.
        start, end = span
        line = text.rfind("\n", 0, start) + 1
        while end < len(text) and text[end] in " \t":
            end += 1
        if end < len(text) and text[end] == ",":
            end += 1
            if end < len(text) and text[end] == "\n":
                end += 1
        else:
            before = text[:line].rstrip()
            if before.endswith(","):
                line = len(before) - 1  # last entry: cut the comma before
            elif end < len(text) and text[end] == "\n":
                end += 1
        new = text[:line] + text[end:]
    else:
        try:
            with open(THEME) as fh:
                colors = json.load(fh)["colors"]
        except (OSError, ValueError, KeyError):
            raise SystemExit(0)  # theme missing or half-written
        block = KEY + ": " + json.dumps(colors, indent=4, sort_keys=True)
        block = block.replace("\n", "\n    ")  # nest under the top level
        if span:
            new = text[:span[0]] + block + text[span[1]:]
        else:
            close = text.rfind("}")
            head = text[:close].rstrip()
            sep = "" if head.endswith(("{", ",")) else ","
            new = head + sep + "\n    " + block + "\n}\n"

    # Write in place, no rename: VSCodium watches the inode.
    if new != text:
        with open(SETTINGS, "w") as fh:
            fh.write(new)
  '';

in {
  # Package: nixpkgs (wrapped), or the distro / cask (null: HM installs none).
  programs.vscodium = {
    enable = true;
    package = if !(molni.useNix "vscodium") then null else if wrap then wrapped else pkgs.vscodium;
    profiles.default.extensions = extensions;
  };
  # No wrapper (cask, AUR): servers have to be on the normal PATH.
  home.packages = lib.optionals (!wrap) lsp.packages;

  # Hand-installed copies of declared extensions (<id>-<version>[-platform]/)
  # would shadow the linked ones.
  home.activation.vscodiumDuplicateExtensions = lib.hm.dag.entryBefore [ "linkGeneration" ] ''
    for id in ${lib.escapeShellArgs (map (e: lib.toLower e.vscodeExtUniqueId) extensions)}; do
      for d in "$HOME/${extRoot}/$id"-[0-9]*; do
        if [ -d "$d" ] && [ ! -L "$d" ]; then run rm -rf $VERBOSE_ARG -- "$d"; fi
      done
    done
  '';

  # Repo file -> User/<name>. A stamp keeps the hashes of the last imported
  # source and of the file written, to see "repo changed" and "edited in UI".
  # No-nix mode (installer links): same links when forceLinks.
  molni.fallbackLinks = lib.mkIf molni.host.forceLinks {
    "${userDir}/settings.json" = "${shared}/user-settings.json";
    "${userDir}/keybindings.json" = "${shared}/keybinds.json";
  };

  # forceLinks: link to the repo files instead (theme sync then writes there).
  home.activation.vscodiumSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    if molni.host.forceLinks then
      molni.forceLink "${shared}/user-settings.json" settingsFile
      + molni.forceLink "${shared}/keybinds.json" "${userDir}/keybindings.json"
    else ''
    vscodium_import() {
      local src=$1 dst=$2 stamp="${stateDir}/$3.sha" new last_src="" last_dst=""
      [ -f "$src" ] || return 0
      new=$(sha256sum < "$src")
      if [ -f "$stamp" ]; then
        { read -r last_src; read -r last_dst; } < "$stamp" || true
      fi
      [ -f "$dst" ] && [ "$new" = "$last_src" ] && return 0
      if [[ -v DRY_RUN ]]; then
        echo "Would import $src -> $dst"
        return 0
      fi
      if [ -f "$dst" ] && [ "$(sha256sum < "$dst")" != "$last_dst" ]; then
        cp -- "$dst" "$dst.bak"
        echo "VSCodium: $dst was edited, saved as $dst.bak"
      fi
      mkdir -p "$(dirname "$dst")" "${stateDir}"
      cp -- "$src" "$dst"
      chmod 644 "$dst"
      printf '%s\n%s\n' "$new" "$(sha256sum < "$dst")" > "$stamp"
      verboseEcho "VSCodium: imported $src"
    }
    vscodium_import "${shared}/user-settings.json" "${settingsFile}" settings
    vscodium_import "${shared}/keybinds.json" "${userDir}/keybindings.json" keybindings
  '');

  # Live mirroring needs systemd (Noctalia is Linux-only anyway).
  systemd.user.services.vscodium-noctalia = lib.mkIf molni.hasSystemd {
    Unit.Description = "Mirror the Noctalia theme into VSCodium settings.json";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe syncScript;
    };
    Install.WantedBy = [ "default.target" ];
  };
  systemd.user.paths.vscodium-noctalia = lib.mkIf molni.hasSystemd {
    Unit.Description = "Watch the Noctalia VSCodium theme file";
    Path.PathChanged = [ themeFile settingsFile ];
    Install.WantedBy = [ "paths.target" ];
  };

  home.file."${extDir}/package.json" = {
    text = builtins.toJSON {
      name = "noctaliatheme";
      displayName = "Noctalia";
      publisher = "noctalia";
      version = "0.0.5";
      engines.vscode = "^1.70.0";
      categories = [ "Themes" ];
      contributes.themes = [{
        label = "Noctalia";
        uiTheme = "vs-dark";
        path = "./themes/NoctaliaTheme-color-theme.json";
      }];
    };

    onChange = ''
      run rm -f $VERBOSE_ARG "$HOME/${extRoot}"/{extensions.json,.init-default-profile-extensions}
      verboseEcho "Regenerating VSCodium extensions.json"
      run ${codium} --list-extensions > /dev/null || true
    '';
  };
}
