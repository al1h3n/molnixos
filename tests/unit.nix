# unit.nix - tests for lib/resolve.nix. Run with `nix flake check`, or quickly:
#   nix eval --raw --impure --expr 'import ./tests/unit.nix { lib = (import <nixpkgs> {}).lib; }'
# Returns a summary string when every test passes, and fails evaluation with a
# list of the broken tests otherwise.
{ lib, resolve ? import ../lib/resolve.nix { inherit lib; } }:
let
  registry = import ../modules/home/registry.nix;
  stack = import ../lib/profiles.nix { inherit lib; };
  # Fake profile set for the stacking tests.
  P = {
    a = { apps = [ "x" ]; preset = "nix"; sources.x = "nix"; };
    b = { profiles = [ "a" ]; apps = [ "y" ]; preset = "hybrid"; links.".l" = "b"; };
    c = { profiles = [ "a" "b" ]; apps = [ "z" ]; links.".l" = "c"; };
    loop1 = { profiles = [ "loop2" ]; apps = [ "1" ]; };
    loop2 = { profiles = [ "loop1" ]; apps = [ "2" ]; };
  };
  stacked = refs: stack.merge (stack.expand P refs);

  host = os: extra: { hostname = "test-${os}"; inherit os; apps = [ ]; } // extra;
  run = os: extra: resolve { host = host os extra; inherit registry; };

  # A tiny fake registry for edge cases the real one may stop covering.
  fake = {
    both = { on = [ "linux" ]; native = { pacman = [ "both-pkg" ]; apk = [ "both-apk" ]; }; };
    nixonly = { on = [ "linux" ]; };
    nativeonly = { on = [ "linux" ]; nix = [ ]; native = { pacman = [ "n1" ]; }; };
    nowhere = { on = [ "linux" ]; nix = [ ]; };
    gui = { on = [ "linux" ]; gui = true; native = { apk = [ "gui-apk" ]; }; };
    mas1 = { on = [ "darwin" ]; nix = [ ]; native = { mas = { A = 1; }; }; };
    mas2 = { on = [ "darwin" ]; nix = [ ]; native = { mas = { B = 2; }; cask = [ "c" ]; }; };
    svc = { on = [ "distro" ]; nix = [ ]; native = { pacman = [ "s" ]; apk = [ "s" ]; }; services = { systemd = [ "s.service" ]; openrc = [ "s" ]; }; };
  };
  runFake = os: extra: resolve { host = host os extra; registry = fake; };

  tests = {
    # NixOS: always nixpkgs, never a native list.
    nixosAllNix = {
      expr = (run "nixos" { apps = [ "hyprland" "kitty" "fish" ]; }).source;
      expected = { hyprland = "nix"; kitty = "nix"; fish = "nix"; };
    };
    nixosNoNative = {
      expr = (run "nixos" { apps = [ "hyprland" "virt-manager" ]; }).native;
      expected = { };
    };
    nixosNoServices = {
      expr = (run "nixos" { apps = [ "virt-manager" ]; }).services;
      expected = { };
    };

    # Arch: rolling distro -> native compositor, nix terminal.
    archHyprlandNative = {
      expr = (run "arch" { apps = [ "hyprland" "kitty" ]; }).source;
      expected = { hyprland = "native"; kitty = "nix"; };
    };
    archNativeList = {
      expr = (run "arch" { apps = [ "hyprland" "fish" "librewolf" ]; }).native;
      expected = { pacman = [ "hyprland" "xdg-desktop-portal-hyprland" "fish" ]; };
    };
    archVirtManagerService = {
      expr = (run "arch" { apps = [ "virt-manager" ]; }).services;
      expected = { systemd = [ "libvirtd.socket" ]; };
    };

    # Debian: Hyprland from nixpkgs (distro one too old), hyprlock impossible.
    debianHyprlandNix = {
      expr = (run "debian" { apps = [ "hyprland" ]; }).source;
      expected = { hyprland = "nix"; };
    };
    debianHyprlockSkipped = {
      expr = map (s: s.name) (run "debian" { apps = [ "hyprlock" ]; }).skipped;
      expected = [ "hyprlock" ];
    };

    # Alpine: OpenRC services, systemd-only apps skipped.
    alpineOpenrc = {
      expr = (run "alpine" { apps = [ "virt-manager" ]; }).services;
      expected = { openrc = [ "libvirtd" ]; };
    };
    alpineSkipsSystemdApps = {
      expr = map (s: s.name) (run "alpine" { apps = [ "airpods" "kitty" ]; }).skipped;
      expected = [ "airpods" ];
    };
    alpineHybridGuiNative = {
      expr = (run "alpine" { preset = "hybrid"; apps = [ "kitty" "lazyvim" ]; }).source;
      expected = { kitty = "native"; lazyvim = "nix"; };
    };

    # macOS: Linux-only apps skipped, nix-less GUI apps become casks.
    darwinSkipsLinuxApps = {
      expr = map (s: s.name) (run "darwin" { apps = [ "hyprland" "kitty" ]; }).skipped;
      expected = [ "hyprland" ];
    };
    darwinLibrewolfCask = {
      expr = (run "darwin" { apps = [ "librewolf" ]; }).native;
      expected = { cask = [ "librewolf" ]; };
    };

    # Per-host overrides win.
    overrideNative = {
      expr = (run "arch" { apps = [ "kitty" ]; sources.kitty = "native"; }).native;
      expected = { pacman = [ "kitty" ]; };
    };
    overrideSkip = {
      expr = (run "arch" { apps = [ "kitty" ]; sources.kitty = "skip"; }).source;
      expected = { };
    };

    # Fallbacks between sources.
    wantNativeButOnlyNix = {
      expr = (runFake "debian" { apps = [ "both" ]; sources.both = "native"; }).source;
      expected = { both = "nix"; };
    };
    wantNixButOnlyNative = {
      expr = (runFake "arch" { apps = [ "nativeonly" ]; }).source;
      expected = { nativeonly = "native"; };
    };
    noSourceSkipped = {
      expr = map (s: s.name) (runFake "arch" { apps = [ "nowhere" ]; }).skipped;
      expected = [ "nowhere" ];
    };
    hybridWithoutNativeFallsBack = {
      expr = (runFake "debian" { preset = "hybrid"; apps = [ "gui" ]; }).source;
      expected = { gui = "nix"; };
    };

    # No-nix preset: native or nothing.
    nativePresetNoNix = {
      expr = (runFake "arch" { preset = "native"; apps = [ "both" "nixonly" ]; }).source;
      expected = { both = "native"; };
    };

    # Merging lists and App Store ids.
    masMerged = {
      expr = (runFake "darwin" { apps = [ "mas1" "mas2" ]; }).native;
      expected = { cask = [ "c" ]; mas = { A = 1; B = 2; }; };
    };
    duplicatesOnce = {
      expr = (runFake "arch" { apps = [ "svc" "svc" ]; }).native;
      expected = { pacman = [ "s" ]; };
    };
    importsOnlyFiles = {
      expr = (run "arch" { apps = [ "cli" "kitty" ]; }).imports;
      expected = [ registry.kitty.file ];
    };

    # System-level modules come with their apps.
    steamOnNixos = {
      expr = with run "nixos" { apps = [ "steam" "gamemode" ]; }; { inherit source; nixos = systemImports.nixos; };
      expected = { source = { steam = "nix"; gamemode = "nix"; }; nixos = [ registry.steam.nixos ]; };
    };
    steamOnMacIsACask = {
      expr = (run "darwin" { apps = [ "steam" ]; }).native;
      expected = { cask = [ "steam" ]; };
    };
    noSystemModulesOffNixos = {
      expr = (run "arch" { apps = [ "steam" ]; }).systemImports.nixos;
      expected = [ ];
    };
    unsupportedIsQuiet = {
      expr = (run "darwin" { apps = [ "hyprland" ]; }).skipped;
      expected = [ { name = "hyprland"; reason = "not supported on darwin"; unsupported = true; } ];
    };
    noSourceIsNotQuiet = {
      expr = map (s: s.unsupported) (run "debian" { apps = [ "hyprlock" ]; }).skipped;
      expected = [ false ];
    };

    # Profiles: includes first, each once, lists add up, last scalar wins.
    profileOrder = {
      expr = (stacked [ "c" ]).apps;
      expected = [ "x" "y" "z" ];
    };
    profileScalarsLastWins = {
      expr = with stacked [ "c" ]; { inherit preset links sources; };
      expected = { preset = "hybrid"; links.".l" = "c"; sources.x = "nix"; };
    };
    profileCycleTerminates = {
      expr = (stacked [ "loop1" ]).apps;
      expected = [ "2" "1" ];
    };
    profileInlineAndRepeat = {
      expr = (stacked [ "a" { apps = [ "inline" ]; } "a" ]).apps;
      expected = [ "x" "inline" ];
    };
    profileUnknownThrows = {
      expr = (builtins.tryEval (builtins.deepSeq (stacked [ "nope" ]) null)).success;
      expected = false;
    };
    realProfilesUseKnownApps = {
      expr = lib.filter (a: !(registry ? ${a})) (lib.concatMap (p: (import ../profiles/${p}).apps or [ ]) (
        lib.filter (f: lib.hasSuffix ".nix" f) (lib.attrNames (builtins.readDir ../profiles))
      ));
      expected = [ ];
    };

    # Bad input fails loudly.
    unknownAppThrows = {
      expr = (builtins.tryEval (builtins.deepSeq (run "arch" { apps = [ "no-such-app" ]; }).source null)).success;
      expected = false;
    };
    unknownOsThrows = {
      expr = (builtins.tryEval (builtins.deepSeq (run "windows" { apps = [ "kitty" ]; }).source null)).success;
      expected = false;
    };

    # Every registry entry is well-formed: known fields, files that exist.
    registryFields = {
      expr = lib.filter (n: (lib.subtractLists
        [ "file" "pkgs" "on" "nix" "prefer" "gui" "native" "services" "nixos" "darwin" "systemManager" ] (lib.attrNames registry.${n})) != [ ])
        (lib.attrNames registry);
      expected = [ ];
    };
    registryFilesExist = {
      expr = lib.filter (n: lib.any (k: registry.${n} ? ${k} && !builtins.pathExists registry.${n}.${k}) [ "file" "nixos" "darwin" "systemManager" ]) (lib.attrNames registry);
      expected = [ ];
    };
    registryNativeKeys = {
      expr = lib.filter (n: (lib.subtractLists
        [ "pacman" "aur" "apt" "apk" "brew" "cask" "mas" ] (lib.attrNames (registry.${n}.native or { }))) != [ ])
        (lib.attrNames registry);
      expected = [ ];
    };
  };

  failures = lib.filterAttrs (_: t: t.expr != t.expected) tests;
  show = name: t: "  ${name}:\n    expected ${builtins.toJSON t.expected}\n    got      ${builtins.toJSON t.expr}";
in
if failures == { } then
  "molni unit tests: ${toString (lib.length (lib.attrNames tests))} passed"
else
  throw "molni unit tests failed:\n${lib.concatStringsSep "\n" (lib.mapAttrsToList show failures)}"
