# resolve.nix - decides, for ONE host, which apps are installed and from where.
#
# This is plain function (no NixOS/Home Manager module system), so it is
# cheap to test: tests/unit.nix calls it with fake hosts and checks answer.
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
#
#   dropped  - [ { name; pkg; } ] single packages left out of an app that
#              still installs (removed from nixpkgs, wrong platform, broken)
#   packagesFor - realPkgs -> [ drv ]: the `pkgs` of every "nix" app, each
#              package checked on its own, so one bad package never takes
#              the others down
#
# Package checks (optional input `pkgs`: nixpkgs for the host's system).
# Every app is judged by its PACKAGES, never by the path of its files:
#   pkgs  - installed; each one checked alone, bad ones dropped with a warning.
#   needs - what its files (Home Manager file, NixOS module) rely on, checked
#           but not installed. Default: pkgs.<app name> when nixpkgs has it.
# A failing `needs`, or every `pkgs` entry failing, makes the WHOLE app
# unusable from nix: no file, no system module, no services, no links. It
# then falls back to the distro package when one is known, else it is
# skipped with a warning. Without `pkgs` (unit tests) nothing is checked.
#
# Trying apps the registry does not list for this OS:
#   host.tryUnsupported = true | [ "app" ... ]. The same package checks
#   decide; a failing tried app warns (unsupported = false).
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

  # One package is usable when it evaluates (removed packages throw), is a
  # derivation, and nixpkgs' own check passes: platforms, broken, unfree and
  # insecure, for the instance it came from.
  usable =
    v:
    let
      r = builtins.tryEval (lib.isDerivation v && (v.meta.available or true));
    in
    r.success && r.value;
  nameOf =
    i: v:
    let
      r = builtins.tryEval (toString (v.pname or v.name));
    in
    if r.success then r.value else "package #${toString i}";

  # Split an app's package lists for one nixpkgs instance.
  checkApp =
    p: name: e:
    let
      installs = if e ? pkgs then e.pkgs p else [ ];
      needs =
        if e ? needs then
          e.needs p
        else if !(e ? pkgs) && p ? ${name} then
          [ p.${name} ]
        else
          [ ];
      kept = lib.filter usable installs;
      badNeeds = lib.filter (x: !usable x.v) (lib.imap1 (i: v: { inherit i v; }) needs);
    in
    {
      inherit kept;
      dropped = lib.concatLists (lib.imap1 (i: v: lib.optional (!usable v) (nameOf i v)) installs);
      missing = map (x: nameOf x.i x.v) badNeeds;
      ok = badNeeds == [ ] && (installs == [ ] || kept != [ ]);
    };

  # Which registry field holds system-level module for each OS.
  systemKind = {
    nixos = "nixos";
    darwin = "darwin";
    arch = "systemManager";
    debian = "systemManager";
    alpine = null; # no system-level nix on Alpine
  };
in
{ host, registry, pkgs ? null }:
let
  os = host.os;
  keys = nativeKeys.${os} or (throw "molni: unknown os '${os}' in host '${host.hostname}'");
  preset = host.preset or "nix";
  overrides = host.sources or { };
  try = host.tryUnsupported or false;

  decide =
    name:
    let
      e =
        registry.${name}
          or (throw "molni: host '${host.hostname}' lists app '${name}', but it is not in modules/home/registry.nix");

      listed = lib.elem os (expand (e.on or [ "all" ]));
      # Not listed for this OS, but the host asked to try it anyway.
      trying = !listed && pkgs != null && (try == true || (lib.isList try && lib.elem name try));
      # A tried app must bring something this OS can use (tailscale's only
      # module is a NixOS one: on macOS it would install nothing).
      payload = e ? file || e ? pkgs || (systemKind.${os} != null && e ? ${systemKind.${os}});
      supported = listed || (trying && payload);
      # Packages of this app in the host's nixpkgs (null: not checked).
      check = if pkgs == null then null else checkApp pkgs name e;
      packagesOk = check == null || check.ok;
      # Where nixpkgs has a working package. Registry `nix` (default `on`)
      # says where it should work; the package check says whether it does.
      nixOk = (trying || lib.elem os (expand (e.nix or e.on or [ "all" ]))) && packagesOk;
      nativePkgs = lib.filterAttrs (k: v: lib.elem k keys && !isEmpty v) (e.native or { });
      nativeOk = nativePkgs != { };

      # What host would like, before checking what is possible.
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
        # No-nix preset cannot fall back to nixpkgs.
        else if preset == "native" then
          "skip"
        # Wanted one source but only other exists: use what exists.
        else if nixOk then
          "nix"
        else if nativeOk then
          "native"
        else
          "skip";

      reason =
        if trying && !payload then
          "tried on ${os}: it has no package, file or ${os} module to use here"
        else if !supported then
          "not supported on ${os}"
        else if wanted == "skip" then
          "disabled in hosts/${host.hostname} (sources.${name} = \"skip\")"
        else if preset == "native" then
          "no ${os} package without nix (its config links are still applied)"
        else if !packagesOk && check.missing != [ ] then
          "needs ${lib.concatStringsSep ", " check.missing}, not available in nixpkgs for ${host.system or os}, and no ${os} package known"
        else if !packagesOk then
          "none of its packages is available in nixpkgs for ${host.system or os}, and no ${os} package known"
        else if trying then
          "tried on ${os} (${host.system or os}): no nixpkgs package for this platform and no ${os} package known"
        else
          "no nixpkgs package and no ${os} package known";
    in
    {
      inherit name source reason;
      # A tried app that fails must warn: the host asked for it.
      unsupported = !supported && !trying;
      file = e.file or null;
      dropped = if source == "nix" && check != null then check.dropped else [ ];
      # Only kind of system module this OS can use.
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
  dropped = lib.concatMap (d: map (pkg: { inherit (d) name; inherit pkg; }) d.dropped) active;
  # Installed with the module system's own pkgs, filtered the same way.
  packagesFor =
    p:
    lib.concatMap (d: lib.filter usable ((registry.${d.name}.pkgs or (_: [ ])) p)) (
      lib.filter (d: d.source == "nix") active
    );
}
