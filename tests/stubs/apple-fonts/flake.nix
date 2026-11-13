# Test stub for github:Lyndeno/apple-fonts.nix: same attribute names, empty
# packages. The real input downloads Apple's .dmg files *while evaluating*,
# which needs network access to Apple's CDN; tests only need the names.
{
  outputs = { self }:
    let
      stub = system: name: derivation {
        inherit name system;
        builder = "/bin/sh";
        args = [ "-c" "mkdir $out" ];
      };
      fonts = system: {
        sf-pro = stub system "sf-pro";
        sf-pro-nerd = stub system "sf-pro-nerd";
        sf-mono = stub system "sf-mono";
        sf-mono-nerd = stub system "sf-mono-nerd";
      };
    in {
      packages = {
        x86_64-linux = fonts "x86_64-linux";
        aarch64-linux = fonts "aarch64-linux";
        aarch64-darwin = fonts "aarch64-darwin";
      };
    };
}
