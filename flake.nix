# flake.nix - MolnixOS v2: one flake for NixOS, macOS, Arch, Debian and Alpine.
#
# hosts/<name>/ = a machine, users/<login>.nix = a person, profiles/ = bundles
# (apps + modules for any OS). lib/default.nix stacks them and builds:
#   nixos  -> nixosConfigurations.<host>                 nixos-rebuild switch --flake .
#   darwin -> darwinConfigurations.<host>                darwin-rebuild switch --flake .
#   arch, debian, alpine
#          -> homeConfigurations."<user>@<host>"         home-manager switch --flake .
#   arch, debian
#          -> systemConfigs.<host>                       system-manager switch --flake . --sudo
# All commands pick right host from machine's hostname by themselves.
{
  description = "MolnixOS - declarative MolniOS for NixOS, macOS, Arch, Debian and Alpine";

  # Binary caches for a plain `nixos-rebuild switch` / `darwin-rebuild` /
  # `nix build` of this flake, before /etc/nix/nix.conf has them (it only gets
  # them AFTER a switch: modules/nix-caches.nix). `molnios` passes them itself
  # (molnios-install lib/caches.sh). Nix asks once per value whether to trust
  # it: answer y twice to remember it (~/.local/share/nix/trusted-settings.json,
  # /root/... under sudo). accept-flake-config stays off on purpose: it would
  # let ANY flake you run pick your substituters.
  #
  # Must be a literal (nix reads it before evaluating), so it copies
  # lib/caches.nix; lib/default.nix fails evaluation if the two drift apart.
  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.lantian.pub/lantian"
      "https://cache.nixos-cuda.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  inputs = {
    # Follow latest channel revision, promoted after Hydra build checks.
    nixpkgs.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ── v2: other operating systems ──────────────────────────────────────
    # macOS system settings (was maconlyos repo).
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Installs Homebrew itself on macOS, declaratively.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    # /etc files + systemd units on Arch/Debian (main branch = nixos-unstable).
    system-manager = {
      url = "github:numtide/system-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Dotfiles repo. Read at evaluation time (hosts file, rofi theme ...), so
    # no `--impure` is needed. Live edits use the checkout on disk instead.
    molnios-shared = {
      url = "github:al1h3n/molnios-shared";
      flake = false;
    };

    # CachyOS release branch, refreshed with other inputs each day.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    # NUR - Nix User Repository, for packages that aren't in nixpkgs. Similar to AUR.
    # Used for Firefox extensions.
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Apple Fonts, SF Pro NUR package.
    #
    # Nested follows: `inputs.nixpkgs.follows` only redirects an input's own
    # nixpkgs, not the nixpkgs its *dependencies* pull in. apple-fonts -> ci ->
    # blueprint dragged in separate nixpkgs of its own. Same story for
    # rust-overlay / naersk / git-hooks chains further down.
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.ci.inputs.blueprint.inputs.nixpkgs.follows = "nixpkgs";
    };

    # Stylix - can change theme of various applications.
    # stylix = {
    #   url = "github:nix-community/stylix";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # yt-x to watch YouTube in shell.
    yt-x = {
      url = "github:Benexl/yt-x";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Spicetify - adjust your Spotify with marketplace and plugins.
    spicetify = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # LazySpotify - Spotify in terminal.
    # lazyspotify = {
    #    url = "github:dubeyKartikay/lazyspotify";
    #    flake = false; # repo has no flake.nix
    #  };

    # lazyvim - custom configuration for nvim.
    lazyvim = {
      url = "github:pfassina/lazyvim-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Anifetch - animated logo in fastfetch.
    anifetch = {
      url = "github:Notenlish/anifetch";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.inputs.nixpkgs.follows = "nixpkgs";
    };

    # Setrixtui - cool tetris (the "fun" app group). Source only: built by
    # pkgs/setrixtui.nix with nixpkgs' Rust, not through its naersk flake.
    setrixtui = {
      url = "github:Mjoyufull/Setrixtui";
      flake = false;
    };

    # Eyedropper to catch color.
    ie-r = {
      url = "github:miaupaw/ie-r";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    };

    # Alt + Tab.
    snappy-switcher = {
      url = "github:OpalAayan/snappy-switcher";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # TUI for toilet, fancy color output.
    tuilet = {
      url = "github:gamache/tuilet";
      flake = false;
    };

    # Minegrub theme for grub2.
    minegrub = {
      url = "github:Lxtharia/minegrub-theme";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Cleaner. Bump with `nix flake update sweeper`.
    sweeper = {
      url = "github:al1h3n/sweeper";
      flake = false;
    };

    # Match pkgs.hyprland's release API; upstream main targets hyprland-git.
    hyprglass = {
      url = "github:hyprnux/hyprglass/hyprland-0.57";
      flake = false;
    };

    # Patched for Noctalia's AirPods plugin; nixpkgs only has upstream.
    librepods-noctalia = {
      url = "github:harveywuk/librepods";
      flake = false;
    };

    # niri-glass = {
    #   url = "github:zaroutt/Niri-glass";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # Another WM for old machines (X11). Built by pkgs/sxwm.nix. To enable,
    # uncomment this, the overlay in lib/default.nix and the registry entry.
    # sxwm = {
    #   url = "github:uint23/sxwm";
    #   flake = false;
    # };

    # 3D environment in hyprland. Two local fixes in pkgs/hypr3d-*.patch,
    # guarded by `nix build .#checks.x86_64-linux.hypr3d-sampling`.
    hypr3d = {
      url = "github:samine825/Hypr3D";
      flake = false;
    };

    # Horizon - Minecraft: Java Edition rewritten in Rust. Its launcher is
    # "horizon" app (profiles/gaming.nix, modules/home/apps/horizon.nix).
    horizon = {
      url = "github:horizon-rust/horizon";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      inherit (nixpkgs) lib;
      molni = import ./lib {
        inherit inputs;
        root = ./.;
      };
      inherit (molni) hosts hostsOf;

      # Each configuration also under its host's `machineName` (when that
      # differs from the folder), because nixos-rebuild, darwin-rebuild,
      # home-manager and system-manager look up the CURRENT hostname. A real
      # host folder with that name always wins.
      nameOf = n: hosts.${n}.primary.machineName;
      withNames =
        cfgs:
        lib.listToAttrs (
          lib.concatMap (n: lib.optional (nameOf n != n) (lib.nameValuePair (nameOf n) cfgs.${n})) (lib.attrNames cfgs)
        )
        // cfgs;

      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      nixosConfigurations = withNames (lib.mapAttrs (_: molni.mkNixos) (hostsOf [ "nixos" ]));
      darwinConfigurations = withNames (lib.mapAttrs (_: molni.mkDarwin) (hostsOf [ "darwin" ]));
      # One per user of each Arch/Debian/Alpine host: "<user>@<host>".
      homeConfigurations = lib.listToAttrs (
        lib.concatMap (
          h:
          lib.concatLists (
            lib.mapAttrsToList (
              user: ctx:
              let
                cfg = molni.mkHome ctx;
              in
              # machineName alias first, so a real "<user>@<folder>" wins.
              lib.optional (ctx.machineName != ctx.hostname) (lib.nameValuePair "${user}@${ctx.machineName}" cfg)
              ++ [ (lib.nameValuePair "${user}@${ctx.hostname}" cfg) ]
            ) h.all
          )
        ) (lib.attrValues (hostsOf [ "arch" "debian" "alpine" ]))
      );
      systemConfigs = withNames (lib.mapAttrs (_: molni.mkSystem) (hostsOf [ "arch" "debian" ]));

      # Plain data for installer, e.g.
      #   nix eval --json .#lib.hosts.nixOS-MolniPC.native
      lib = molni // {
        hosts = lib.mapAttrs (_: molni.hostInfo) hosts;
        # Same hosts with preset = "native" (no nix): what `export-fallback` writes.
        fallback = lib.mapAttrs (_: molni.fallbackInfo) (hostsOf [ "darwin" "arch" "debian" "alpine" ]);
      };

      # Tools installer runs, from this flake's own pinned inputs:
      #   nix run .#home-manager -- switch --flake .
      #   nix run .#system-manager -- switch --flake . --sudo     (Linux)
      #   sudo nix run .#darwin-rebuild -- switch --flake .       (macOS, first time)
      packages = forSystems (
        pkgs:
        let
          system = pkgs.stdenv.hostPlatform.system;
        in
        { home-manager = inputs.home-manager.packages.${system}.home-manager; }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          system-manager = inputs.system-manager.packages.${system}.default;
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
          darwin-rebuild = inputs.nix-darwin.packages.${system}.darwin-rebuild;
        }
      );

      # `nix run .#export-fallback` - writes fallback/<host>/{packages,links}.txt
      # so installer's no-nix mode needs no nix at all.
      apps = forSystems (pkgs: {
        export-fallback = {
          type = "app";
          program = lib.getExe (pkgs.callPackage ./tools/export-fallback.nix { });
        };
      });

      # `nix flake check` - pure unit tests of the resolver (fast, no nixpkgs
      # build), plus headless render test of patched Hypr3D on Linux.
      checks = forSystems (
        pkgs:
        {
          unit = pkgs.runCommand "molni-unit-tests" { } ''
            echo ${lib.escapeShellArg (import ./tests/unit.nix { inherit lib; resolve = molni.resolve; })}
            touch $out
          '';
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          hypr3d-sampling = pkgs.callPackage ./pkgs/test-hypr3d-sampling.nix {
            hypr3d = pkgs.callPackage ./pkgs/hypr3d.nix {
              src = inputs.hypr3d;
              inherit (pkgs.hyprlandPlugins) mkHyprlandPlugin;
            };
          };
        }
      );

      formatter = forSystems (pkgs: pkgs.nixfmt);
    };
}
