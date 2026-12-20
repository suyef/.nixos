{ inputs, lib, ... }:
{
  imports = [
    inputs.noctalia.homeModules.default
  ];

  # Keep the service available on demand. Folio owns the tray and notifications.
  systemd.user.services.noctalia.Install.WantedBy = lib.mkForce [];

  programs.noctalia = {
    enable = true;
    systemd = {
      enable = true;
    };
  };

}
