# bootloader-cleanup.nix - removes the boot loader that is NOT in use.
#
# Switching between GRUB and systemd-boot (or installing stock NixOS with
# systemd-boot, then MolnixOS with GRUB) leaves the old one on the EFI
# partition and in the firmware's boot list. Firmware may keep starting it
# ("Linux Boot Manager" first in BootOrder), and it only knows the old
# generations: the new system is built but never booted. Nothing else
# removes these files: nix-collect-garbage only deletes generations, and
# each boot loader only manages its own files.
#
# Runs after the boot loader install on every switch/boot (extraInstallCommands):
#   GRUB in use        -> removes EFI/systemd, loader/, EFI/nixos (systemd-boot's
#                         kernels), an empty EFI/Linux, and the firmware entries
#                         named "Linux Boot Manager".
#   systemd-boot in use -> removes EFI/<GRUB id> and EFI/NixOS-boot (NixOS's
#                         default GRUB id), grub/ and kernels/ (GRUB's copies),
#                         and the firmware entries with those names.
# The fallback EFI/BOOT/BOOT<arch>.EFI is replaced by the active loader when it
# holds the old one, so the disk stays bootable without firmware entries.
# Other systems (EFI/Microsoft, other distros' folders) are never touched.
# Firmware entries are removed only when the active loader has its own entry.
{ config, lib, pkgs, ... }:
let
  efi = config.boot.loader.efi;
  grub = config.boot.loader.grub;
  useGrub = grub.enable && grub.efiSupport;
  useSystemdBoot = config.boot.loader.systemd-boot.enable;
  # GRUB's folder on the EFI partition, as NixOS names it (MolnixOS-boot here).
  # A mirroredBoots entry can set its own id; the first one is used.
  grubId =
    let m = lib.head (grub.mirroredBoots ++ [ { efiBootloaderId = null; } ]);
    in if m.efiBootloaderId or null != null then m.efiBootloaderId
    else config.system.nixos.distroName + lib.replaceStrings [ "/" ] [ "-" ] efi.efiSysMountPoint;

  cleanup = pkgs.writeShellApplication {
    name = "bootloader-cleanup";
    runtimeInputs = with pkgs; [ coreutils gnugrep util-linux efibootmgr ];
    text = ''
      mode=$1 esp=$2 grub_id=$3 touch_nvram=$4
      say() { echo "bootloader-cleanup: $*"; }

      if ! mountpoint -q "$esp"; then
        say "$esp is not mounted, nothing removed."
        exit 0
      fi
      efi="$esp/EFI"
      # FAT ignores case, bash globs do not.
      shopt -s nocaseglob nullglob

      remove() {
        local p
        for p in "$@"; do
          if [ -e "$p" ]; then
            rm -rf -- "$p"
            say "removed $p"
          fi
        done
      }

      # Fallback loader: put the active one there if it holds the old one.
      # $1 marker string of the old loader's binary, $2 prefix of the active
      # loader's binary (grub -> grubx64.efi), $3 folder of that binary.
      fix_fallback() {
        local f arch new
        for f in "$efi"/BOOT/BOOT*.EFI; do
          grep -aq -- "$1" "$f" || continue
          arch=''${f##*/}
          arch=''${arch:4}
          arch=''${arch%.*}
          new="$3/$2''${arch,,}.efi"
          if [ -f "$new" ]; then
            cp -- "$new" "$f"
            say "fallback $f now starts $new"
          fi
        done
      }

      entries=""
      if [ "$touch_nvram" = 1 ]; then
        entries=$(efibootmgr 2>/dev/null || true)
      fi
      # Prints "<number> <label>" for every firmware boot entry.
      list_entries() {
        local line rest label
        while IFS= read -r line; do
          [[ $line =~ ^Boot([0-9A-Fa-f]{4})\*?[[:space:]](.*)$ ]] || continue
          rest=''${BASH_REMATCH[2]}
          label=''${rest%%$'\t'*}
          label=''${label%"''${label##*[![:space:]]}"}
          echo "''${BASH_REMATCH[1]} $label"
        done <<<"$entries"
      }
      has_entry() { list_entries | cut -d' ' -f2- | grep -qxF -- "$1"; }
      drop_entries() {
        local n label want
        while read -r n label; do
          for want in "$@"; do
            if [ "$label" = "$want" ] && efibootmgr -q -b "$n" -B; then
              say "removed firmware entry Boot$n ($label)"
            fi
          done
        done < <(list_entries)
      }

      case $mode in
        grub)
          active="$efi/$grub_id"
          if [ -z "$(echo "$active"/grub*.efi)" ]; then
            say "no GRUB in $active, nothing removed."
            exit 0
          fi
          fix_fallback "systemd-boot" grub "$active"
          remove "$efi/systemd" "$esp/loader" "$efi/nixos"
          rmdir "$efi/Linux" 2>/dev/null && say "removed empty $efi/Linux"
          if has_entry "$grub_id"; then drop_entries "Linux Boot Manager"; fi
          ;;
        systemd-boot)
          active="$efi/systemd"
          if [ -z "$(echo "$active"/systemd-boot*.efi)" ]; then
            say "no systemd-boot in $active, nothing removed."
            exit 0
          fi
          fix_fallback "grub_mod_init" systemd-boot "$active"
          remove "$efi/$grub_id" "$efi/NixOS-boot" "$esp/grub" "$esp/kernels" /boot/grub /boot/kernels
          if has_entry "Linux Boot Manager"; then drop_entries "$grub_id" "NixOS-boot"; fi
          ;;
      esac
      exit 0
    '';
  };

  run = mode: lib.escapeShellArgs [
    (lib.getExe cleanup) mode efi.efiSysMountPoint grubId
    (if efi.canTouchEfiVariables then "1" else "0")
  ];
in
{
  boot.loader.grub.extraInstallCommands = lib.mkIf useGrub (lib.mkAfter (run "grub"));
  boot.loader.systemd-boot.extraInstallCommands = lib.mkIf useSystemdBoot (lib.mkAfter (run "systemd-boot"));
}
