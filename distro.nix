# distro.nix - the one place that names this distro and sets its defaults.
# Fork MolnixOS? Edit THIS file; no other file hard-codes a name, repo or
# default. Plain data, no imports.
{
  name = "MolnixOS";

  # GitHub repos (`owner/repo`) the installer and modules clone from.
  dotfilesRepo = "al1h3n/molnios-shared"; # dotfiles, used when a user names no other
  installerRepo = "al1h3n/molnios-install"; # provides the `molnios` command
  # Branch of each repo; "" = the repo's default branch. A user, profile or
  # host overrides with `dotfiles = { branch = "dev"; }` /
  # `installer = { repo = "me/fork"; branch = "dev"; }`. The CLI flags
  # -sb / -ib still win over everything.
  dotfilesBranch = "";
  installerBranch = "";

  # Fallback for every host field below. A host, profile or user file
  # overrides any of them by setting the same key.
  defaults = {
    osName = "MolnixOS"; # NixOS: boot entries + /etc/os-release NAME (ID stays nixos)
    splash = "Welcome to MolniOS!"; # minegrub splash text
    timeZone = "UTC";
    kernel = "zen"; # NixOS: zen | latest | default | cachyos-<variant> (modules/nixos/system/kernel.nix)
    ramSize = 16; # GB, sizes the hibernation swapfile
    stateVersion = "26.11"; # of a NEW machine; hosts pin their own
    preset = "nix"; # nix | hybrid | native
    caches = true; # binary caches of lib/caches.nix (false = cache.nixos.org only)
    cursor = "clay_white"; # folder in molnios-shared/cursors
    gtkTheme = "adw-gtk3-dark";
    browser = ""; # default web browser: firefox | librewolf | "" = auto (first one listed in apps)
    # Backups kept of a file in the way of a managed one: <file>.backup (newest),
    # then .backup.1 ... .backup.<N-1>. 1 = one, replaced each time. 0 = none.
    backups = 1;
    # Configs apps write (niri dir, VSCodium settings/keybindings): true = links
    # to the live dotfiles checkout (app edits land in the repo). false = own
    # copies (repo changes do not reach them). molni.links always link.
    forceLinks = true;
  };
}