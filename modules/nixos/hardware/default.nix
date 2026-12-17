# Default hardware configurations.
{ pkgs, variables, ... }: {
  hardware.enableAllFirmware = true;

  # Audio - PipeWire.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;  # For 32-bit apps like Steam
    pulse.enable = true;       # PulseAudio compatibility
    # No `jack.enable`: deprecated in 27.05 and not needed for normal desktop
    # audio. A JACK-only app runs with `nix shell nixpkgs#pipewire.jack -c pw-jack <app>`.
  };
  security.rtkit.enable = true; # Real-time priority for audio

  # Bluetooth.
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Experimental = true; # Battery level of headphones.
  };
  services.blueman.enable = true;

  # Wi-Fi. (iwd backend never starts wpa_supplicant, nothing to disable.)
  hardware.wirelessRegulatoryDatabase = true;
  networking.networkmanager = {
    enable = true;
    wifi = {
      backend = "iwd";
      powersave = false;
    };
  };

  # GPU. Vendor modules (nvidia/, amd.nix, arc.nix...) only add their driver.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # Add user to groups.
  users.users.${variables.username}.extraGroups = [
    "networkmanager" # Manage wifi without sudo.
    "video"
  ];

  # External displays.
  hardware.i2c.enable = true;

  # VDPAU on top of VA-API (spicetify/Spotify GPU acceleration).
  hardware.graphics.extraPackages = [ pkgs.libvdpau-va-gl ];

  environment.systemPackages = with pkgs; [
    networkmanagerapplet # nm-applet tray icon (niri autostart).
    nvtop # GPU monitor, every vendor (was nvtopPackages.<vendor>).

    # External display manager.
    ddcutil
  ];
}
