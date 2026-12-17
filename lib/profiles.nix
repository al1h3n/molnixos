# profiles.nix - stack profiles, host and user into one plain attrset.
#
# *profile* is reusable bundle, e.g. profiles/gaming.nix:
#   {
#     profiles = [ "desktop" ];              # other profiles it builds on
#     apps = [ "gaming" "kitty" ];           # registry apps (modules/home/registry.nix)
#     homeModules = [ ./my-module.nix ];     # extra Home Manager modules
#     nixosModules = [ ... ];                # extra NixOS modules
#     darwinModules = [ ... ];               # extra nix-darwin modules
#     systemModules = [ ... ];               # extra system-manager modules (Arch, Debian)
#     sources = { kitty = "native"; };       # nix | native | skip, per app
#     links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; };
#     templates = { };                       # same, for rendered files (@HOME@ ...)
#     dotfiles = { repo = "me/my-dotfiles"; branch = "dev"; path = "/home/me/dots"; };
#     installer = { repo = "me/my-installer"; branch = "dev"; };
#     preset = "hybrid";                     # any other field: last one wins
#   }
# A profile can be referenced by name ("gaming" = profiles/gaming.nix), by path
# (./my-profile.nix, for profiles that live next to host or user), or written
# inline as attrset.
{ lib }:
let
  # Lists are concatenated, attrsets merged, everything else: last one wins.
  listKeys = [ "apps" "modules" "homeModules" "nixosModules" "darwinModules" "systemModules" ];
  attrKeys = [ "sources" "links" "templates" "dotfiles" "installer" ];

  merge2 =
    a: b:
    let
      present = keys: lib.filter (k: a ? ${k} || b ? ${k}) keys;
    in
    a
    // b
    // lib.genAttrs (present listKeys) (k: (a.${k} or [ ]) ++ (b.${k} or [ ]))
    // lib.genAttrs (present attrKeys) (k: (a.${k} or { }) // (b.${k} or { }));

  # Profile reference -> { key; value } (key detects cycles and duplicates).
  load =
    all: ref:
    if builtins.isAttrs ref then
      { key = null; value = ref; } # inline: always applied, never deduplicated
    else if builtins.isPath ref then
      { key = toString ref; value = import ref; }
    else
      {
        key = ref;
        value = all.${ref} or (throw "molni: unknown profile '${ref}'. Known: ${lib.concatStringsSep ", " (lib.attrNames all)}");
      };

  # Depth first: a profile's own `profiles` come before it. Each profile is
  # used once, even if several others include it.
  expandFrom =
    all: start: refs:
    lib.foldl' (
      acc: ref:
      let
        p = load all ref;
      in
      if p.key != null && lib.elem p.key acc.seen then
        acc
      else
        let
          inner = expandFrom all (acc.seen ++ lib.optional (p.key != null) p.key) (p.value.profiles or [ ]);
        in
        {
          seen = inner.seen;
          layers = acc.layers ++ inner.layers ++ [ (removeAttrs p.value [ "profiles" ]) ];
        }
    ) { seen = start; layers = [ ]; } refs;
in
{
  inherit merge2;

  # expand <all profiles> [ refs ] -> [ layer ... ] in application order.
  expand = all: refs: (expandFrom all [ ] refs).layers;

  # Same, but profiles named in `skip` (and what only they pull in) are left out.
  expandWithout = all: skip: refs: (expandFrom all skip refs).layers;

  # merge [ layer ... ] -> one attrset.
  merge = lib.foldl' merge2 { };
}
