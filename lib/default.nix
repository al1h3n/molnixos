# lib/default.nix - turns hosts, users and profiles into NixOS / nix-darwin /
# Home Manager / system-manager configurations.
#
#   hosts/<name>/default.nix   one machine: os, system, hardware, host profiles
#   users/<login>.nix          one person: personal profiles, apps, dotfiles
#   profiles/<name>.nix        reusable bundles (lib/profiles.nix)
#
# For every (host, user) pair the layers are stacked into one "context":
#   host's profiles -> host file -> user's profiles -> user file
# Context looks like old single host file (os, user, home, apps...),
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
  distro = import ../distro.nix;
  # flake.nix nixConfig has to repeat this list as a literal; stop evaluation
  # (every host, the installer's `nix eval`) as soon as the two differ.
  cacheList =
    let
      list = import ./caches.nix;
      flakeCfg = (import ../flake.nix).nixConfig;
    in
    assert lib.assertMsg (
      flakeCfg.extra-substituters == map (c: c.url) list
      && flakeCfg.extra-trusted-public-keys == map (c: c.key) list
    ) "flake.nix nixConfig must list the same caches, in the same order, as lib/caches.nix";
    list;

  # Binary caches for one context (lib/caches.nix), [] when `caches = false`.
  cachesFor =
    ctx:
    let
      on = lib.filter (c: (c.when or (_: true)) ctx) cacheList;
      enable = ctx.caches or true;
    in
    {
      inherit enable;
      substituters = lib.optionals enable (map (c: c.url) on);
      keys = lib.optionals enable (map (c: c.key) on);
    };

  # Overlays used on every OS. They only add attributes, nothing is built
  # unless module uses one of them.
  overlays = [
    inputs.nur.overlays.default
    (final: prev: {
      tuilet = final.callPackage ../pkgs/tuilet.nix { src = inputs.tuilet; };
      setrixtui = final.callPackage ../pkgs/setrixtui.nix { src = inputs.setrixtui; };
      # sxwm = final.callPackage ../pkgs/sxwm.nix { src = inputs.sxwm; };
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

  # nixpkgs per system, made once and shared: standalone Home Manager uses
  # it, and lib/resolve.nix checks every app's packages against it (an app
  # whose packages are gone on that platform is dropped with a warning).
  pkgsFor = lib.genAttrs [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ] (
    system:
    import inputs.nixpkgs {
      inherit system overlays;
      config.allowUnfree = true;
    }
  );

  # Home Manager modules from other flakes. They only declare options, so
  # importing them everywhere is free and keeps every host's option set equal.
  homeSharedModules = [
    inputs.spicetify.homeManagerModules.spicetify
    inputs.lazyvim.homeManagerModules.default
  ];

  # Dotfiles repo used when a user names no other (distro.nix).
  defaultDotfiles = distro.dotfilesRepo;

  # ── Loading ─────────────────────────────────────────────────────────────
  # <dir>/<name>.nix -> { <name> = import; }, skipping _templates and examples.
  loadFiles =
    dir:
    lib.mapAttrs' (f: _: lib.nameValuePair (lib.removeSuffix ".nix" f) (import (dir + "/${f}"))) (
      lib.filterAttrs (f: t: t == "regular" && lib.hasSuffix ".nix" f && !lib.hasPrefix "_" f) (
        builtins.readDir dir
      )
    );

  # Every folder in hosts/ with default.nix (folders starting with "_" are templates).
  loadDirs =
    dir:
    lib.mapAttrs (name: _: import (dir + "/${name}")) (
      lib.filterAttrs (n: t: t == "directory" && !lib.hasPrefix "_" n && builtins.pathExists (dir + "/${n}/default.nix")) (
        builtins.readDir dir
      )
    );

  profiles = loadFiles (root + "/profiles");
  users = loadFiles (root + "/users");
  hostFiles = loadDirs (root + "/hosts");

  # ── One context per (host, user) ────────────────────────────────────────
  # Host keys that steer the stacking and are not layer content.
  hostOnly = [ "profiles" "exclude" "excludeProfiles" "userOverrides" ];
  context =
    hostname: hostFile: id:
    let
      userFile = users.${id} or (throw "molni: hosts/${hostname} lists user '${id}', but there is no users/${id}.nix");
      # Account name: the file name, unless the file says `login = "..."`.
      # That lets several files (users/al1h3n.nix, users/al1h3n-laptop.nix)
      # describe the same login on different hosts.
      user = userFile.login or id;
      # This host's tweaks for this one user (hosts/<h>/default.nix `userOverrides`),
      # by login (what `molnios -fl/-kb` writes) or by file name (wins).
      override =
        let uo = hostFile.userOverrides or { };
        in (uo.${user} or { }) // (uo.${id} or { });
      expandP = refs: stack.expandWithout profiles (hostFile.excludeProfiles or [ ]) refs;
      merged = stack.merge (
        expandP (hostFile.profiles or [ ])
        ++ [ (removeAttrs hostFile hostOnly) ]
        ++ expandP (userFile.profiles or [ ])
        ++ [ (removeAttrs userFile [ "profiles" "login" "hosts" ]) ]
        ++ expandP (override.profiles or [ ])
        ++ [ (removeAttrs override [ "profiles" ]) ]
      );
      home = userFile.home or (if hostFile.os == "darwin" then "/Users/${user}" else "/home/${user}");
      lshared = userFile.lshared or "${home}/.local/share/molnios";
      dotfiles = { repo = defaultDotfiles; branch = distro.dotfilesBranch; } // (merged.dotfiles or { });
      installer = { repo = distro.installerRepo; branch = distro.installerBranch; } // (merged.installer or { });
    in
    distro.defaults
    // {
      apps = [ ];
      sources = { };
      links = { };
      templates = { };
      modules = [ ];
      homeModules = [ ];
      nixosModules = [ ];
      darwinModules = [ ];
      systemModules = [ ];
      mediaPath = "${lshared}/molnios-media/wallpapers";
      # Where installer clones molnixos and molnios-install.
      flakePath = "${lshared}/molnixos";
      installerPath = "${lshared}/molnios-install";
    }
    // merged
    // {
      # Network name of the machine (networking.hostName). The host folder
      # name stays the flake key (`hostname`); flake.nix also lists every
      # configuration under this name, so auto-pick by hostname still works.
      machineName = merged.machineName or hostname;
      # Facts that no profile or user may change.
      inherit hostname user home lshared;
      inherit (hostFile) os system;
      users = hostUsers hostname hostFile;
      inherit installer;
      dotfiles = dotfiles // { path = dotfiles.path or merged.sharedPath or "${lshared}/shared"; };
      sharedPath = dotfiles.path or merged.sharedPath or "${lshared}/shared";
      # Host `exclude` drops single apps this machine should not get.
      apps = lib.subtractLists (hostFile.exclude or [ ]) (lib.unique (merged.apps or [ ]));
    };

  # Host lists its users, or gets every user file in users/ that is not
  # restricted to other hosts (`hosts = [ "MolniLaptop" ];` in the user file).
  hostUsers =
    hostname: hostFile:
    let
      here = id: (users.${id}.hosts or null) == null || lib.elem hostname users.${id}.hosts;
      list = hostFile.users or (lib.filter here (lib.attrNames users));
    in
    if list == [ ] then throw "molni: no users. Add users/<login>.nix (copy users/_template.nix)." else list;

  # All contexts of one host: { <user> = ctx; }, plus the primary one (first
  # user) for system-level settings.
  hostContexts =
    hostname: hostFile:
    let
      ids = hostUsers hostname hostFile;
      ctxs = map (context hostname hostFile) ids;
      logins = map (c: c.user) ctxs;
      # Keyed by account name; two files for one login on one host is a mistake.
      all =
        if lib.length (lib.unique logins) != lib.length logins then
          throw "molni: hosts/${hostname} gets two user files for the same login (${lib.concatStringsSep ", " ids}). List one in `users = [ ... ]` or restrict one with `hosts = [ ... ]`."
        else
          lib.listToAttrs (map (c: lib.nameValuePair c.user c) ctxs);
    in
    {
      inherit all;
      primary = lib.head ctxs;
    };

  hosts = lib.mapAttrs hostContexts hostFiles;

  # ── Module arguments ────────────────────────────────────────────────────
  # What every module gets as the `molni` argument.
  mkMolni =
    ctx:
    let
      r = resolve { host = ctx; inherit registry; pkgs = pkgsFor.${ctx.system}; };
      # `molni-backup <path>`: moves path to <path>.backup, rotating older ones
      # (host `backups` = how many). Home Manager's backupCommand, forceLink.
      backup =
        assert lib.assertMsg (lib.isInt ctx.backups && ctx.backups >= 0) "molni: backups must be a number >= 0";
        pkgsFor.${ctx.system}.writeShellScript "molni-backup" ''
          n=${toString ctx.backups} f=$1
          slot() { if [ "$1" -eq 0 ]; then echo "$f.backup"; else echo "$f.backup.$1"; fi; }
          if [ "$n" -eq 0 ]; then rm -rf -- "$f"; exit 0; fi
          rm -rf -- "$(slot $((n - 1)))"
          for ((i = n - 1; i > 0; i--)); do
            if [ -e "$(slot $((i - 1)))" ] || [ -L "$(slot $((i - 1)))" ]; then mv -- "$(slot $((i - 1)))" "$(slot "$i")"; fi
          done
          mv -- "$f" "$(slot 0)"
        '';
    in
    {
      host = ctx;
      inherit registry distro;
      inherit (ctx) os;
      resolved = r;
      caches = cachesFor ctx; # modules/nix-caches.nix, installer first run
      isNixos = ctx.os == "nixos";
      isDarwin = ctx.os == "darwin";
      isLinux = ctx.os != "darwin";
      hasSystemd = lib.elem ctx.os [ "nixos" "arch" "debian" ];
      shared = ctx.sharedPath; # LIVE dotfiles checkout (string)
      src = inputs.molnios-shared; # STORE copy (flake input)
      # `molni.useNix "kitty"` - true when kitty comes from nixpkgs here.
      useNix = name: (r.source.${name} or null) == "nix";
      enabled = name: r.source ? ${name};
      inherit backup;
      # Activation snippet: dst becomes a symlink to src (live checkout); a real
      # file/dir in the way goes through molni-backup.
      forceLink =
        src: dst:
        let
          s = lib.escapeShellArg src;
          d = lib.escapeShellArg dst;
        in
        ''
          if [ "$(readlink ${d} 2>/dev/null)" != ${s} ]; then
            if [ -e ${d} ] && [ ! -L ${d} ]; then
              run ${backup} ${d}
              echo "molni: ${dst} backed up"
            fi
            run mkdir -p "$(dirname ${d})"
            run ln -sfn ${s} ${d}
          fi
        '';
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
          networking.hostName = ctx.machineName;
          # osName: os-release NAME/PRETTY_NAME and boot entry titles. ID stays
          # "nixos" (system.nixos.distroId), so tools that detect NixOS still do.
          system.nixos.distroName = ctx.osName;
          # Every user gets an account; the host's configuration.nix adds groups etc.
          users.users = lib.mapAttrs (_: c: {
            isNormalUser = lib.mkDefault true;
            home = lib.mkDefault c.home;
          }) h.all;
        }
        ../modules/nixos/system/kernel.nix # boot.kernelPackages from host `kernel`
        ../modules/nix-caches.nix # binary caches from lib/caches.nix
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
      # (next to whatever host's darwin.nix lists itself).
      natives = map (c: (mkMolni c).resolved.native) (lib.attrValues h.all);
      collect = key: lib.unique (lib.concatMap (n: n.${key} or [ ]) natives);
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = { inherit inputs; } // argsFor ctx;
      modules = [
        {
          nixpkgs.hostPlatform = ctx.system;
          nixpkgs.overlays = overlays;
          networking.hostName = ctx.machineName;
          # Required since nix-darwin 25.05 for every per-user setting
          # (system.defaults, homebrew). See nix-darwin PR #1341.
          system.primaryUser = ctx.user;
          users.users = lib.mapAttrs (_: c: { home = c.home; }) h.all;
          homebrew.brews = collect "brew";
          homebrew.casks = collect "cask";
          homebrew.masApps = lib.foldl' (acc: n: acc // (n.mas or { })) { } natives;
        }
        ../modules/nix-caches.nix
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
      pkgs = pkgsFor.${ctx.system};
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
        ../modules/nix-caches.nix
      ]
      ++ h.primary.modules
      ++ systemModulesOf h "systemManager" "systemModules";
    };

  # Plain data for the installer: `nix eval --json .#lib.hosts.<name>`.
  # Cheap - it never evaluates nixpkgs. Packages and services are union
  # over all users (distro installs them system-wide anyway).
  hostInfo =
    h:
    let
      rs = lib.mapAttrs (_: c: (mkMolni c).resolved) h.all;
      union = f: lib.unique (lib.concatMap f (lib.attrValues rs));
      keys = lib.unique (lib.concatMap (r: lib.attrNames r.native) (lib.attrValues rs));
    in
    {
      inherit (h.primary) os system hostname machineName flakePath installerPath;
      # Names the installer falls back to for a user that is not on this host yet.
      distro = { inherit (distro) dotfilesRepo installerRepo dotfilesBranch installerBranch; };
      users = lib.attrNames h.all;
      native = lib.genAttrs (lib.remove "mas" keys) (k: union (r: r.native.${k} or [ ]));
      services = lib.genAttrs [ "systemd" "openrc" ] (i: union (r: r.services.${i} or [ ]));
      # Per user: where their dotfiles come from and go, and their preset.
      perUser = lib.mapAttrs (_: c: { inherit (c) dotfiles installer preset; }) h.all;
      skipped = union (r: warnLines r);
      preset = h.primary.preset;
      # Installer: makes the very first switch use these (lib/caches.sh).
      caches = cachesFor h.primary;
    };

  # The no-nix view of a host (preset = "native"): distro packages, services,
  # and every symlink/template Home Manager would have made, for primary
  # user. Needs Home Manager evaluation for links (seconds).
  fallbackInfo =
    h:
    let
      ctx = h.primary;
      # Packages: what distro can provide without nix.
      r = (mkMolni (ctx // { preset = "native"; })).resolved;
      # Links: from normal context - config link needs no nix, so apps
      # without distro package still get their dotfiles.
      cfg = (mkHome ctx).config;
      # Exported for ANY user: exporting user's paths become placeholders
      # that installer fills in (checkout first, it may be inside home).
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
      skipped = warnLines r;
      options = { inherit (ctx) backups forceLinks; };
    };

  # What the installer prints after "skipped:" (apps and single packages).
  warnLines =
    r:
    map (s: "${s.name}: ${s.reason}") (lib.filter (s: !s.unsupported) r.skipped)
    ++ map (d: "${d.name}: package ${d.pkg} left out (not available here)") r.dropped;

  # Filter on the host file, so one host without users breaks only itself.
  hostsOf = oses: lib.filterAttrs (n: _: lib.elem hostFiles.${n}.os oses) hosts;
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
