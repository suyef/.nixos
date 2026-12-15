{...}: {
  imports = [
    ../modules/core/boot.nix
    ../modules/core/crash-recovery.nix
    ../modules/core/networking.nix
    ../modules/core/nix.nix
    ../modules/core/security.nix
    ../modules/hardware/audio.nix
    ../modules/hardware/graphics.nix
    ../modules/desktop/fonts.nix
    ../modules/desktop/wayland.nix
    ../modules/services/docker.nix
    ../modules/services/printing.nix
    ../modules/services/samba.nix
    ../modules/services/flatpak.nix
    ../modules/services/auto-update.nix
    ../modules/programs/steam.nix
    ../modules/programs/packages.nix
    ../modules/users/suyef.nix
  ];

  # Timezone and locale (common to all hosts)
  services.automatic-timezoned.enable = true;
  i18n.defaultLocale = "en_US.UTF-8";

  # Use Cloudflare-based geolocation service
  services.geoclue2 = {
    enable = true;
    geoProviderUrl = "https://cloudflare-location-service.dreamingcodes.workers.dev/";
  };

  dreamingoptimal.optimization.enable = true;

  # Ensure geoclue starts after NetworkManager to avoid WiFi scan race conditions
  systemd.services.geoclue.after = ["NetworkManager.service"];
  systemd.services.geoclue.wants = ["NetworkManager.service"];

  # State version
  system.stateVersion = "26.05";

  # Disable NixOS options & HTML documentation to speed up rebuilds
  documentation.nixos.enable = false;
  documentation.doc.enable = false;
}
