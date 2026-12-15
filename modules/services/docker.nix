{pkgs, ...}: {
  virtualisation.docker = {
    enable = true;
    # Socket-activate dockerd on demand instead of blocking boot (+1.3s saved)
    enableOnBoot = false;
  };

  environment.systemPackages = with pkgs; [
    oxker
  ];
}
