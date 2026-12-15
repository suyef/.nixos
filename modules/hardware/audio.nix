{...}: {
  services.pulseaudio.enable = false;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # Use `pw-jack <cmd>` instead of deprecated global LD_LIBRARY_PATH injection
    jack.enable = false;
    systemWide = false;
    wireplumber.enable = true;
  };
}
