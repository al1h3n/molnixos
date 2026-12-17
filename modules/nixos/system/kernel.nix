# kernel.nix - boot.kernelPackages from the host file's `kernel` (one word).
# Imported on every NixOS host by lib/default.nix; set `kernel` in
# hosts/<name>/default.nix (default in distro.nix), never kernelPackages.
#
#   kernel = "zen";                         -> pkgs.linuxPackages_zen
#   kernel = "latest";                      -> pkgs.linuxPackages_latest
#   kernel = "default";                     -> pkgs.linuxPackages (nixpkgs LTS)
#   kernel = "cachyos-bore-lto-x86_64-v3";  -> pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto-x86_64-v3
#
# Names are package SETS (kernel + its modules: nvidia, v4l2loopback...), so
# "linux-cachyos-..." (a bare kernel) is never the right thing here.
{ lib, pkgs, variables, ... }:
let
  k = variables.kernel;
  cachy = pkgs.cachyosKernels or { };
  sets = {
    default = pkgs.linuxPackages;
  }
  // lib.optionalAttrs (lib.hasPrefix "cachyos" k) {
    ${k} = cachy."linuxPackages-${k}" or null;
  }
  // lib.optionalAttrs (pkgs ? "linuxPackages_${k}") {
    ${k} = pkgs."linuxPackages_${k}";
  };
  known =
    [ "default" ]
    ++ map (lib.removePrefix "linuxPackages_") (
      lib.filter (n: builtins.match "linuxPackages_[a-z0-9_]+" n != null) (lib.attrNames pkgs)
    )
    ++ map (lib.removePrefix "linuxPackages-") (lib.filter (lib.hasPrefix "linuxPackages-") (lib.attrNames cachy));
in
{
  boot.kernelPackages = lib.mkDefault (
    if (sets.${k} or null) != null then
      sets.${k}
    else
      throw "molni: unknown kernel '${k}' (hosts/<name>/default.nix `kernel`). Known: ${lib.concatStringsSep ", " known}"
  );
}
