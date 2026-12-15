{
  inputs,
  lib,
  config,
  ...
}: let
  inherit (lib) mkDefault mkEnableOption mkIf;
  cfg = config.dreamingoptimal.optimization;
in {
  imports = [
    ./ram.nix
    ./swap-fallback.nix
    ./process-tuning.nix
    ./sysctl.nix
    ./bpftune.nix
    ./cachykernel.nix
    ./scx.nix
    ./fstrim.nix
    ./envfs.nix
    ./battery.nix
  ];

  options.dreamingoptimal.optimization = {
    enable = mkEnableOption "DreamingOptimal optimization profile";

    ram.enable = mkEnableOption "compressed RAM swap (zram)";
    swapFallback.enable = mkEnableOption "disk swap fallback when zram is exhausted";
    processTuning.enable = mkEnableOption "process priority and OOM tuning";
    sysctl.enable = mkEnableOption "kernel sysctl tuning";
    bpftune.enable = mkEnableOption "bpftune";
    cachykernel.enable = mkEnableOption "CachyOS kernel";
    scx.enable = mkEnableOption "sched_ext userspace scheduler (scx_lavd)";
    fstrim.enable = mkEnableOption "periodic SSD TRIM";
    envfs.enable = mkEnableOption "envfs mount timeout fix";
    # Laptop-only; opt-in per host.
    battery.enable = mkEnableOption "laptop battery optimization (device runtime PM)";
  };

  config = mkIf cfg.enable {
    dreamingoptimal.optimization = {
      ram.enable = mkDefault true;
      swapFallback.enable = mkDefault true;
      processTuning.enable = mkDefault true;
      sysctl.enable = mkDefault true;
      bpftune.enable = mkDefault true;
      cachykernel.enable = mkDefault true;
      scx.enable = mkDefault true;
      fstrim.enable = mkDefault true;
      envfs.enable = mkDefault true;
    };
  };
}
