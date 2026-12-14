# macOS (nix-darwin) modules shared by every darwin host.
# Ported from maconlyos repo, with its evaluation errors fixed
# (bug history: commit messages).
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
