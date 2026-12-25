{...}: {
  # Local offline speech-to-text daemon (Whisper via PipeWire -> wtype/wl-copy).
  # Hotkeys are handled natively by Hyprland (home/config/hypr/hyprland.lua).
  services.voxtype = {
    enable = true;
    loadModels = ["base.en"];
    settings = {
      hotkey.enabled = false;
      output = {
        mode = "type";
        fallback_to_clipboard = true;
      };
      whisper = {
        model = "base.en";
        language = "en";
      };
    };
  };
}
