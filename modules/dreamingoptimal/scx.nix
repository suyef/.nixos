{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.dreamingoptimal.optimization.scx;
in {
  options.dreamingoptimal.optimization.scx = {
    scheduler = lib.mkOption {
      type = lib.types.str;
      default = "scx_lavd";
      description = "sched_ext scheduler to run via scx-loader on the CachyOS kernel.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.scx-loader = {
      enable = true;
      schedsPackages = [pkgs.scx.rustscheds];
      config.default_sched = cfg.scheduler;
    };
  };
}
