# wiki.nixos.org/wiki/NVIDIA
# Only what differs from the NixOS module's defaults. Already done by it:
# nouveau blacklisted, modesetting (driver >= 535), nvidia-settings, the VA-API
# driver (hardware.nvidia.videoAcceleration), the `stable` driver branch.
{ ... }: {
  services.xserver.videoDrivers = [ "nvidia" ]; # Turns the NVIDIA module on.
  hardware.nvidia = {
    # Open kernel modules: required on RTX 50xx, recommended from RTX 20xx (Turing).
    # GTX 9xx/10xx: set false and branch = "legacy_580". NixOS asks for an explicit choice.
    open = true;

    # Keeps VRAM across sleep/hibernate (no corruption after waking up).
    # With driver >= 595 and open modules it uses kernel suspend notifiers.
    powerManagement.enable = true;
    # The VRAM copy goes to a disk folder, never to a RAM-backed /tmp.
    moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";

    # Driver branch: "stable" (default), "production", "new_feature", "beta",
    # "latest", "legacy_580" (GTX 9xx/10xx). Older cards: `package = ...legacy_470`.
    # branch = "latest";
  };
}
