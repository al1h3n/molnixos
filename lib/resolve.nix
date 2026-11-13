# resolve.nix - decides, for ONE host, which apps are installed and from where.
#
# This is a plain function (no NixOS/Home Manager module system), so it is
# cheap to test: tests/unit.nix calls it with fake hosts and checks the answer.
#
# Input:
#   host     - an attrset from hosts/<name>/default.nix
#              host.preset: "nix" (default) | "hybrid" | "native" (no nix)
#   registry - modules/home/registry.nix (every app MolniOS knows about)
#
# Output (all plain data):
#   source   - { kitty = "nix"; hyprland = "native"; ... } for every enabled app
#   imports  - Home Manager files to import (config for enabled apps)
#   native   - { pacman = [ ... ]; aur = [ ... ]; ... } packages the installer
#              must install with the distro package manager
#   services - { systemd = [ ... ]; openrc = [ ... ]; } units to enable
#   systemImports - { nixos = [ ... ]; darwin = [ ... ]; systemManager = [ ... ]; }
#              system-level modules of the enabled apps (registry fields)
#   skipped  - [ { name; reason; unsupported; } ] apps that cannot work here;
#              unsupported = "this OS never has it" (shown quietly, no warning)
{ lib }:
let
  # OS families. An app's `on`, `nix` and `prefer` lists may use these names.
  families = {
    all = [ "nixos" "darwin" "arch" "debian" "alpine" ];
    linux = [ "nixos" "arch" "debian" "alpine" ];
    systemd = [ "nixos" "arch" "debian" ]; # Alpine uses OpenRC.
    distro = [ "arch" "debian" "alpine" ]; # Linux that is NOT NixOS.
    nonNixos = [ "darwin" "arch" "debian" "alpine" ];
  };
  expand = names: lib.unique (lib.concatMap (n: families.${n} or [ n ]) names);

  # Which keys of an app's `native` attrset belong to which OS.
  #   arch: official repos first, AUR (needs paru/yay) second.
  nativeKeys = {
    nixos = [ ];
    darwin = [ "brew" "cask" "mas" ];
    arch = [ "pacman" "aur" ];
    debian = [ "apt" ];
    alpine = [ "apk" ];
  };

  initOf = {
    nixos = null; # NixOS enables services itself.
    darwin = null; # launchd agents come from nix-darwin.
    arch = "systemd";
    debian = "systemd";
    alpine = "openrc";
  };

  isEmpty = v: v == [ ] || v == { } || v == null;

  # Which registry field holds the system-level module for each OS.
  systemKind = {
    nixos = "nixos";
    darwin = "darwin";
    arch = "systemManager";
    debian = "systemManager";
    alpine = null; # no system-level nix on Alpine
  };
in
{ host, registry }:
let
  os = host.os;
  keys = nativeKeys.${os} or (throw "molni: unknown os '${os}' in host '${host.hostname}'");
  preset = host.preset or "nix";
  overrides = host.sources or { };

  decide =
    name:
    let
      e =
        registry.${name}
          or (throw "molni: host '${host.hostname}' lists app '${name}', but it is not in modules/home/registry.nix");

      supported = lib.elem os (expand (e.on or [ "all" ]));
      # Where nixpkgs has a working package. Defaults to "everywhere it is supported".
      nixOk = lib.elem os (expand (e.nix or e.on or [ "all" ]));
      nativePkgs = lib.filterAttrs (k: v: lib.elem k keys && !isEmpty v) (e.native or { });
      nativeOk = nativePkgs != { };

      # What the host would like, before checking what is possible.
      wanted =
        if overrides ? ${name} then
          overrides.${name}
        else if preset == "native" then
          "native" # no nix at all: distro packages + plain symlinks
        else if os == "nixos" then
          "nix"
        else if lib.elem os (expand (e.prefer or [ ])) then
          "native" # nix works badly here (PAM, setuid, drivers, login shell...)
        else if preset == "hybrid" && (e.gui or false) then
          "native" # hybrid preset: GUI apps from the distro, CLI from nix
        else
          "nix";

      source =
        if !supported then
          "skip"
        else if wanted == "skip" then
          "skip"
        else if wanted == "native" && nativeOk then
          "native"
        else if wanted == "nix" && nixOk then
          "nix"
        # The no-nix preset cannot fall back to nixpkgs.
        else if preset == "native" then
          "skip"
        # Wanted one source but only the other exists: use what exists.
        else if nixOk then
          "nix"
        else if nativeOk then
          "native"
        else
          "skip";

      reason =
        if !supported then
          "not supported on ${os}"
        else if wanted == "skip" then
          "disabled in hosts/${host.hostname} (sources.${name} = \"skip\")"
        else if preset == "native" then
          "no ${os} package without nix (its config links are still applied)"
        else
          "no nixpkgs package and no ${os} package known";
    in
    {
      inherit name source reason;
      unsupported = !supported;
      file = e.file or null;
      # Only the kind of system module this OS can use.
      system = lib.genAttrs [ "nixos" "darwin" "systemManager" ] (
        k: if k == systemKind.${os} then lib.toList (e.${k} or [ ]) else [ ]
      );
      native = if source == "native" then nativePkgs else { };
      services =
        if source == "native" && initOf.${os} != null then
          (e.services or { }).${initOf.${os}} or [ ]
        else
          [ ];
    };

  decisions = map decide (lib.unique (host.apps or [ ]));
  active = lib.filter (d: d.source != "skip") decisions;

  # { pacman = [ a b ]; aur = [ c ]; } collected over all native apps.
  # `mas` (App Store) is an attrset name -> id, every other key is a list.
  native =
    let
      collect = k: lib.unique (lib.concatMap (d: d.native.${k} or [ ]) active);
      lists = lib.genAttrs (lib.remove "mas" keys) collect;
      mas = lib.foldl' (acc: d: acc // (d.native.mas or { })) { } active;
    in
    lib.filterAttrs (_: v: v != [ ]) lists // lib.optionalAttrs (mas != { }) { inherit mas; };
in
# A typo in `os` must fail loudly, not quietly skip every app.
assert lib.assertOneOf "os in hosts/${host.hostname or "?"}" os (lib.attrNames nativeKeys);
assert lib.assertOneOf "preset in hosts/${host.hostname or "?"}" preset [ "nix" "hybrid" "native" ];
{
  inherit os preset;
  source = lib.listToAttrs (map (d: lib.nameValuePair d.name d.source) active);
  imports = lib.filter (f: f != null) (map (d: d.file) active);
  inherit native;
  services = lib.optionalAttrs (initOf.${os} != null) {
    ${initOf.${os}} = lib.unique (lib.concatMap (d: d.services) active);
  };
  systemImports = lib.genAttrs [ "nixos" "darwin" "systemManager" ] (
    k: lib.unique (lib.concatMap (d: d.system.${k}) active)
  );
  skipped = map (d: { inherit (d) name reason unsupported; }) (lib.filter (d: d.source == "skip") decisions);
}
