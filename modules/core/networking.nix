{...}: {
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

  # Use geoclue to automatically set regulatory domain based on location
  location.provider = "geoclue2";

  services.resolved = {
    enable = true;
    # Use opportunistic DoT so WARP can intercept DNS when connected,
    # while still encrypting DNS when WARP is off
    settings = {
      Resolve = {
        DNSOverTLS = "opportunistic";
        ResolveUnicastSingleLabel = "yes";
        MulticastDNS = "resolve";
        FallbackDNS = [
          "1.1.1.1#cloudflare-dns.com"
          "1.0.0.1#cloudflare-dns.com"
          "2606:4700:4700::1111#cloudflare-dns.com"
          "2606:4700:4700::1001#cloudflare-dns.com"
        ];
      };
    };
  };

  networking = {
    nameservers = [
      "1.1.1.1#cloudflare-dns.com"
      "1.0.0.1#cloudflare-dns.com"
      "2606:4700:4700::1111#cloudflare-dns.com"
      "2606:4700:4700::1001#cloudflare-dns.com"
    ];
    useDHCP = false;
    dhcpcd.enable = false; # NetworkManager handles DHCP
    networkmanager = {
      enable = true;
      unmanaged = [
        "lo"
        "docker0"
        "virbr0"
      ];
      dns = "systemd-resolved";
      connectionConfig = {
        # Keep DHCP/internal DNS on plain DNS; global resolved DNS still uses DoT.
        "connection.dns-over-tls" = "no";
        # Allow DHCP DNS as fallback, 1.1.1.1 remains primary via networking.nameservers
        "ipv4.ignore-auto-dns" = false;
        "ipv6.ignore-auto-dns" = false;
      };
      wifi = {
        powersave = false;
        macAddress = "stable-ssid";
      };
    };
  };

  systemd.network.wait-online.enable = false;
  systemd.services.NetworkManager-wait-online.enable = false;

  services.cloudflare-warp.enable = true;

  hardware.wirelessRegulatoryDatabase = true;

  networking.firewall = {
    checkReversePath = "loose";
    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      } # KDE Connect
    ];
    allowedUDPPortRanges = [
      # KDE Connect
      {
        from = 1714;
        to = 1764;
      }
      # chromecast
      {
        from = 32768;
        to = 60999;
      }
    ];
  };
}
