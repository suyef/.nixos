{pkgs, ...}: {
  services.samba = {
    enable = false;

    openFirewall = true;

    settings = {
      homes = {
        browseable = "no";
        "read only" = "no";
        "guest ok" = "no";
      };
      public = {
        path = "/mnt/Shares/Public";
        browseable = "yes";
        "read only" = "no";
        "guest ok" = "yes";
        "create mask" = "0644";
        "directory mask" = "0755";
        "force user" = "username";
        "force group" = "groupname";
      };
    };
  };

  # To make SMB mounting easier on the command line
  environment.systemPackages = with pkgs; [cifs-utils];

  # mDNS for Samba (disabled by default; resolved handles .local resolution)
  services.avahi = {
    enable = false;
    nssmdns4 = true;
  };
}
