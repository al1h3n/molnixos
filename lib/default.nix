# lib/default.nix - turns hosts, users and profiles into NixOS / nix-darwin /
# Home Manager / system-manager configurations.
#
#   hosts/<name>/default.nix   one machine: os, system, hardware, host profiles
#   users/<login>.nix          one person: personal profiles, apps, dotfiles
#   profiles/<name>.nix        reusable bundles (lib/profiles.nix)
#
# For every (host, user) pair the layers are stacked into one "context":
#   host's profiles -> host file -> user's profiles -> user file
# A context looks like the old single host file (os, user, home, apps...),
# so every module keeps reading `molni.host.<field>` as before.
#
#   mkNixos / mkDarwin  -> full system + Home Manager for each user
#   mkHome              -> standalone Home Manager, one per user (Arch, Debian, Alpine)
#   mkSystem            -> system-manager config (Arch, Debian: /etc + systemd)
#   hostInfo            -> plain data the installer reads with `nix eval`
{ inputs, root }:
let
  inherit (inputs.nixpkgs) lib;
  resolve = import ./resolve.nix { inherit lib; };
  stack = import ./profiles.nix { inherit lib; };
  registry = import ../modules/home/registry.nix;

  # Overlays used on every OS. They only add attributes, nothing is built
  # unless a module actually uses one of them.
  overlays = [
    inputs.nur.overlays.default
    (final: prev: {
      tuilet = final.callPackage ../pkgs/tuilet.nix { src = inputs.tuilet; };
      setrixtui = final.callPackage ../pkgs/setrixtui.nix { src = inputs.setrixtui; };
      # yazi with RAR extraction everywhere it is used (one store path, no collisions).
      yazi = prev.yazi.override { _7zz = final._7zz-rar; };
    })
    (final: prev: {
      hyprglass = final.callPackage ../pkgs/hyprglass.nix {
        src = inputs.hyprglass;
        inherit (final.hyprlandPlugins) mkHyprlandPlugin;
      };
      hypr3d = final.callPackage ../pkgs/hypr3d.nix {
        src = inputs.hypr3d;
        inherit (final.hyprlandPlugins) mkHyprlandPlugin;
      };
    })
  ];

  # Home Manager modules from other flakes. They only declare options, so
  # importing them everywhere is free and keeps every host's option set equal.
  homeSharedModules = [
    inputs.spicetify.homeManagerModules.spicetify
    inputs.lazyvim.homeManagerModules.default
  ];

  # The MolniOS dotfiles repo, used when a user names no other.
  defaultDotfiles = "al1h3n/molnios-shared";

  # ── Loading ─────────────────────────────────────────────────────────────
  # <dir>/<name>.nix -> { <name> = import; }, skipping _templates and examples.
  loadFiles =
    dir:
    lib.mapAttrs' (f: _: lib.nameValuePair (lib.removeSuffix ".nix" f) (import (dir + "/${f}"))) (
      lib.filterAttrs (f: t: t == "regular" && lib.hasSuffix ".nix" f && !lib.hasPrefix "_" f) (
        builtins.readDir dir
      )
    );

  # Every folder in hosts/ with a default.nix.
  loadDirs =
    dir:
    lib.mapAttrs (name: _: import (dir + "/${name}")) (
      lib.filterAttrs (n: t: t == "directory" && builtins.pathExists (dir + "/${n}/default.nix")) (
        builtins.readDir dir
      )
    );

  profiles = loadFiles (root + "/profiles");
  users = loadFiles (root + "/users");
  hostFiles = loadDirs (root + "/hosts");

  # ── One context per (host, user) ────────────────────────────────────────
  context =
    hostname: hostFile: user:
    let
      userFile = users.${user} or (throw "molni: hosts/${hostname} lists user '${user}', but there is no users/${user}.nix");
      merged = stack.merge (
        stack.expand profiles (hostFile.profiles or [ ])
        ++ [ (removeAttrs hostFile [ "profiles" ]) ]
        ++ stack.expand profiles (userFile.profiles or [ ])
        ++ [ (removeAttrs userFile [ "profiles" ]) ]
      );
      home = userFile.home or (if hostFile.os == "darwin" then "/Users/${user}" else "/home/${user}");
      lshared = userFile.lshared or "${home}/.local/share/molnios";
      dotfiles = { repo = defaultDotfiles; } // (merged.dotfiles or { });
    in
    {
      preset = "nix"; # nix | hybrid | native
      apps = [ ];
      sources = { };
      links = { };
      templates = { };
      stateVersion = "26.05";
      modules = [ ];
      homeModules = [ ];
      nixosModules = [ ];
      darwinModules = [ ];
      systemModules = [ ];
      mediaPath = "${lshared}/molnios-media/wallpapers";
      # Where the installer clones molnixos and molnios-install.
      flakePath = "${lshared}/molnixos";
      installerPath = "${lshared}/molnios-install";
    }
    // merged
    // {
      # Facts that no profile or user may change.
      inherit hostname user home lshared;
      inherit (hostFile) os system;
      users = hostUsers hostFile;
      dotfiles = dotfiles // { path = dotfiles.path or merged.sharedPath or "${lshared}/shared"; };
      sharedPath = dotfiles.path or merged.sharedPath or "${lshared}/shared";
      apps = lib.unique (merged.apps or [ ]);
    };

  # A host lists its users, or gets every user in users/.
  hostUsers =
    hostFile:
    let
      list = hostFile.users or (lib.attrNames users);
    in
    if list == [ ] then throw "molni: no users. Add users/<login>.nix (copy users/_template.nix)." else list;

  # All contexts of one host: { <user> = ctx; }, plus the primary one (first
  # user) for system-level settings.
  hostContexts =
    hostname: hostFile:
    let
      all = lib.genAttrs (hostUsers hostFile) (context hostname hostFile);
    in
    {
      inherit all;
      primary = all.${lib.head (hostUsers hostFile)};
    };

  hosts = lib.mapAttrs hostContexts hostFiles;

  # ── Module arguments ────────────────────────────────────────────────────
  # What every module gets as the `molni` argument.
  mkMolni =
    ctx:
    let
      r = resolve { host = ctx; inherit registry; };
    in
    {
      host = ctx;
      inherit registry;
      inherit (ctx) os;
      resolved = r;
      isNixos = ctx.os == "nixos";
      isDarwin = ctx.os == "darwin";
      isLinux = ctx.os != "darwin";
      hasSystemd = lib.elem ctx.os [ "nixos" "arch" "debian" ];
      shared = ctx.sharedPath; # LIVE dotfiles checkout (string)
      src = inputs.molnios-shared; # STORE copy (flake input)
      # `molni.useNix "kitty"` - true when kitty comes from nixpkgs here.
      useNix = name: (r.source.${name} or null) == "nix";
      enabled = name: r.source ? ${name};
    };

  argsFor = ctx: {
    molni = mkMolni ctx;
    variables = import ./variables.nix {
      host = ctx;
      src = inputs.molnios-shared;
    };
  };

  # One user's Home Manager modules. molni/variables are per user, so they are
  # module arguments of that user (NixOS/darwin Home Manager shares one
  # extraSpecialArgs between all users).
  homeModulesFor =
    ctx:
    let
      args = argsFor ctx;
    in
    [
      { _module.args = args; }
      ../modules/home/core.nix
    ]
    ++ args.molni.resolved.imports
    ++ ctx.homeModules;

  hmIntegration = h: {
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = homeSharedModules;
      users = lib.mapAttrs (_: ctx: { imports = homeModulesFor ctx; }) h.all;
    };
  };

  # System-level modules every user's apps and profiles ask for, once each.
  systemModulesOf =
    h: kind: extra:
    lib.unique (
      lib.concatMap (ctx: (mkMolni ctx).resolved.systemImports.${kind} ++ ctx.${extra}) (lib.attrValues h.all)
    );

  # ── Builders ────────────────────────────────────────────────────────────
  mkNixos =
    h:
    let
      ctx = h.primary;
    in
    lib.nixosSystem {
      specialArgs = { inherit inputs; } // argsFor ctx;
      modules = [
        {
          nixpkgs.hostPlatform = ctx.system;
          nixpkgs.overlays = overlays ++ [ inputs.nix-cachyos-kernel.overlays.pinned ];
          networking.hostName = ctx.hostname;
          # Every user gets an account; the host's configuration.nix adds groups etc.
          users.users = lib.mapAttrs (_: c: {
            isNormalUser = lib.mkDefault true;
            home = lib.mkDefault c.home;
          }) h.all;
        }
        inputs.home-manager.nixosModules.home-manager
        inputs.minegrub.nixosModules.default
        (hmIntegration h)
      ]
      ++ ctx.modules
      ++ systemModulesOf h "nixos" "nixosModules";
    };

  mkDarwin =
    h:
    let
      ctx = h.primary;
      # Apps whose source is "native", for every user, become Homebrew entries
      # (next to whatever the host's darwin.nix lists itself).
      natives = map (c: (mkMolni c).resolved.native) (lib.attrValues h.all);
      collect = key: lib.unique (lib.concatMap (n: n.${key} or [ ]) natives);
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = { inherit inputs; } // argsFor ctx;
      modules = [
        {
          nixpkgs.hostPlatform = ctx.system;
          nixpkgs.overlays = overlays;
          networking.hostName = ctx.hostname;
          # Required since nix-darwin 25.05 for every per-user setting
          # (system.defaults, homebrew). See nix-darwin PR #1341.
          system.primaryUser = ctx.user;
          users.users = lib.mapAttrs (_: c: { home = c.home; }) h.all;
          homebrew.brews = collect "brew";
          homebrew.casks = collect "cask";
          homebrew.masApps = lib.foldl' (acc: n: acc // (n.mas or { })) { } natives;
        }
        inputs.nix-homebrew.darwinModules.nix-homebrew
        inputs.home-manager.darwinModules.home-manager
        (hmIntegration h)
      ]
      ++ ctx.modules
      ++ systemModulesOf h "darwin" "darwinModules";
    };

  mkHome =
    ctx:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = import inputs.nixpkgs {
        system = ctx.system;
        inherit overlays;
        config.allowUnfree = true;
      };
      extraSpecialArgs = { inherit inputs; };
      modules = homeSharedModules ++ homeModulesFor ctx;
    };

  mkSystem =
    h:
    inputs.system-manager.lib.makeSystemConfig {
      extraSpecialArgs = { inherit inputs; } // argsFor h.primary;
      modules = [
        { nixpkgs.hostPlatform = h.primary.system; }
        ../modules/system-manager
      ]
      ++ h.primary.modules
      ++ systemModulesOf h "systemManager" "systemModules";
    };

  # Plain data for the installer: `nix eval --json .#lib.hosts.<name>`.
  # Cheap - it never evaluates nixpkgs. Packages and services are the union
  # over all users (the distro installs them system-wide anyway).
  hostInfo =
    h:
    let
      rs = lib.mapAttrs (_: c: (mkMolni c).resolved) h.all;
      union = f: lib.unique (lib.concatMap f (lib.attrValues rs));
      keys = lib.unique (lib.concatMap (r: lib.attrNames r.native) (lib.attrValues rs));
    in
    {
      inherit (h.primary) os system hostname flakePath installerPath;
      users = lib.attrNames h.all;
      native = lib.genAttrs (lib.remove "mas" keys) (k: union (r: r.native.${k} or [ ]));
      services = lib.genAttrs [ "systemd" "openrc" ] (i: union (r: r.services.${i} or [ ]));
      # Per user: where their dotfiles come from and go, and their preset.
      perUser = lib.mapAttrs (_: c: { inherit (c) dotfiles preset; }) h.all;
      skipped = union (r: map (s: "${s.name}: ${s.reason}") (lib.filter (s: !s.unsupported) r.skipped));
      preset = h.primary.preset;
    };

  # The no-nix view of a host (preset = "native"): distro packages, services,
  # and every symlink/template Home Manager would have made, for the primary
  # user. Needs a Home Manager evaluation for the links (seconds).
  fallbackInfo =
    h:
    let
      ctx = h.primary;
      # Packages: what the distro can provide without nix.
      r = (mkMolni (ctx // { preset = "native"; })).resolved;
      # Links: from the normal context - a config link needs no nix, so apps
      # without a distro package still get their dotfiles.
      cfg = (mkHome ctx).config;
      # Exported for ANY user: the exporting user's paths become placeholders
      # that the installer fills in (checkout first, it may be inside home).
      portable =
        attrs:
        lib.mapAttrs' (
          k: v: lib.nameValuePair (unexpand k) (unexpand v)
        ) attrs;
      unexpand = lib.replaceStrings [ ctx.sharedPath ctx.home ] [ "@SHARED@" "@HOME@" ];
    in
    {
      inherit (r) native services;
      links = portable (cfg.molni.links // cfg.molni.fallbackLinks);
      templates = portable cfg.molni.templates;
      skipped = map (s: "${s.name}: ${s.reason}") (lib.filter (s: !s.unsupported) r.skipped);
    };

  hostsOf = oses: lib.filterAttrs (_: h: lib.elem h.primary.os oses) hosts;
in
{
  inherit
    resolve
    registry
    profiles
    users
    hosts
    hostsOf
    mkNixos
    mkDarwin
    mkHome
    mkSystem
    hostInfo
    fallbackInfo
    ;
}
