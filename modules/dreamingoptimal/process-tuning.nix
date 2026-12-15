{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.dreamingoptimal.optimization.processTuning;
in {
  config = lib.mkIf cfg.enable {
    services.ananicy = {
      enable = true;
      package = pkgs.ananicy-cpp;
      rulesProvider = pkgs.ananicy-rules-cachyos;
      extraRules = [
        {
          name = "rust-analyzer";
          type = "Service";
          oom_score_adj = 300;
        }
        {
          name = "rust-analyzer-p";
          type = "Service";
          oom_score_adj = 300;
        }
        {
          name = "sccache";
          type = "BG_CPUIO";
        }
        {
          name = "opencode";
          type = "Doc-View";
        }
        {
          name = "helium";
          type = "Doc-View";
        }
        {
          name = "helium_crashpad";
          type = "BG_CPUIO";
        }
        {
          name = "fish";
          type = "Doc-View";
        }
        {
          name = "noctalia";
          type = "LowLatency_RT";
        }
        {
          name = "quickshell";
          type = "LowLatency_RT";
        }
        {
          name = "ssh";
          type = "LowLatency_RT";
        }
        {
          name = "ModemManager";
          type = "BG_CPUIO";
        }
        {
          name = "wpa_supplicant";
          type = "BG_CPUIO";
        }
        {
          name = "accounts-daemon";
          type = "Service";
        }
        {
          name = "nsncd";
          type = "Service";
        }
        {
          name = "acpid";
          type = "Service";
        }
        {
          name = "automatic-timez";
          type = "Service";
        }
        {
          name = "determinate-nix";
          type = "BG_CPUIO";
        }
        {
          name = "mount.envfs";
          type = "Service";
        }
        {
          name = "wl-clip-persist";
          type = "Service";
        }
        {
          name = "vicinae";
          type = "Service";
        }
        {
          name = "warp-svc";
          type = "IN_DIFF";
        }
        {
          name = "warp-taskbar";
          type = "IN_DIFF";
        }
        {
          name = "watchdogd";
          type = "Service";
          oom_score_adj = -1000;
        }
        {
          name = "pipewire";
          sched = "fifo";
          rtprio = 88;
          nice = -20;
          ioclass = "best-effort";
        }
        {
          name = "pipewire-pulse";
          sched = "fifo";
          rtprio = 78;
          nice = -20;
          ioclass = "best-effort";
        }
        {
          name = "wireplumber";
          sched = "fifo";
          rtprio = 68;
          nice = -20;
          ioclass = "best-effort";
        }
      ];
    };

    systemd.oomd = {
      enable = true;
      enableRootSlice = true;
      enableUserSlices = true;
      enableSystemSlice = true;
      settings.OOM = {
        "DefaultMemoryPressureDurationSec" = "20s";
      };
    };
  };
}
