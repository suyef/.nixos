{pkgs, ...}: {
  # Folio authenticates through the same PAM service as its fallback locker.
  security.pam.services.swaylock = {};
  hardware.bluetooth.enable = true;
  hardware.i2c.enable = true; # ddcutil on displays without a backlight device
  services.upower.enable = true;

  # System-wide MIME associations to ensure consistency with portal usage
  xdg.mime = {
    enable = true;
    defaultApplications = {
      "application/pdf" = "zen.desktop";
      "x-scheme-handler/http" = "zen.desktop";
      "x-scheme-handler/https" = "zen.desktop";
      "text/html" = "zen.desktop";
    };
  };

  xdg.portal = {
    xdgOpenUsePortal = true;
    enable = true;

    config = {
      hyprland = {
        default = [
          "hyprland"
          "gtk"
          "kde"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" "kde" ];
        "org.freedesktop.impl.portal.OpenURI" = "kde";
      };
      plasma = {
        default = [
          "kde"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = "kde";
        "org.freedesktop.impl.portal.OpenURI" = "kde";
      };
    };

    extraPortals = with pkgs; [
      xdg-desktop-portal-termfilechooser
      xdg-desktop-portal-gtk
      kdePackages.xdg-desktop-portal-kde
      kdePackages.kwallet
    ];
  };

  services.envfs.enable = true;

  services.xserver.enable = true;

  services.displayManager.defaultSession = "hyprland";

  services.displayManager.ly = {
    enable = true;
    settings.tty = 2;
  };

  services.desktopManager.plasma6.enable = true;
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    konsole
    kate
    elisa
    krdp
    plasma-browser-integration
    plasma-workspace-wallpapers
    discover
  ];

  # Set the menu prefix so kbuildsycoca6 knows to look for plasma-applications.menu
  environment.sessionVariables = {
    XDG_MENU_PREFIX = "plasma-";
  };

  # Symlink instead of builtins.readFile to eliminate Import From Derivation (IFD)
  environment.etc."xdg/menus/plasma-applications.menu".source =
    "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
    package = pkgs.hyprland;
    portalPackage = pkgs.xdg-desktop-portal-hyprland;
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Centralized storage for coredumps (coredumpctl list)
  systemd.coredump.enable = true;

  # dconf needed for GTK apps and virt-manager
  programs.dconf.enable = true;

  environment.etc."ovmf".source = "${pkgs.OVMF.fd}/FV";
}
