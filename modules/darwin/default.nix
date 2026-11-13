# macOS (nix-darwin) modules shared by every darwin host.
# Ported from the maconlyos repo, with its evaluation errors fixed
# (see docs/PLAN.md, "Bugs found").
{ ... }: {
  imports = [
    ./defaults.nix
    ./dns.nix
    ./hosts.nix
    ./homebrew.nix
    ./nix.nix
    ./sweeper.nix
  ];
}
