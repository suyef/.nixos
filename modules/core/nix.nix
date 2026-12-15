{
  config,
  lib,
  inputs,
  ...
}: let
  flakeNixConfig = (import ../../flake.nix).nixConfig;
  # Exclude `self` so edits to ~/.nixos do not rewrite /etc/nix/nix.custom.conf
  # or pin a copy of the flake source tree into every system generation.
  pinnedInputs = lib.filterAttrs (name: _: name != "self") inputs;
in {
  nix = rec {
    # Channels are dead, long live flakes
    channel.enable = false;

    # Keep UI responsive without starving nix-daemon builds on idle priority
    daemonCPUSchedPolicy = "batch";
    daemonIOSchedClass = "best-effort";
    daemonIOSchedPriority = 5;

    # Deduplicate on a weekly timer instead of synchronously on every store write
    optimise = {
      automatic = true;
      dates = ["weekly"];
    };

    settings = {
      # Enable parallel evaluation (Determinate Nix 3.11+)
      eval-cores = 0;

      # Use scheduled nix.optimise instead of synchronous per-build hardlinking
      auto-optimise-store = false;

      # Trigger GC below 5 GiB free and free up to 15 GiB
      min-free = 5 * 1024 * 1024 * 1024;
      max-free = 15 * 1024 * 1024 * 1024;

      # Binary caches (system-level, no --accept-flake-config prompt needed)
      builders-use-substitutes = true;
      substituters = lib.mkForce flakeNixConfig.substituters;
      trusted-public-keys =
        lib.mkForce ([
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          ]
          ++ flakeNixConfig.extra-trusted-public-keys);
      connect-timeout = 3;
      fallback = true;

      # We are using flakes, so enable the experimental features
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # Users allowed to use Nix
      allowed-users = [
        "@wheel"
        "@nix"
      ];
      trusted-users = ["@wheel"];

      # Max number of parallel jobs
      max-jobs = "auto";

      # https://github.com/NixOS/nix/issues/8890#issuecomment-1703988345
      nix-path = nixPath;

      sandbox = true;
    };

    # Make legacy nix commands consistent as well
    nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;

    # Automatically pin registries based on inputs (excluding `self`)
    registry = lib.mapAttrs (_: v: {flake = v;}) pinnedInputs;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Avoid duplicating nixpkgs paths into NIX_PATH and the system registry
  nixpkgs.flake.setNixPath = false;
  nixpkgs.flake.setFlakeRegistry = false;

  # Standard SSL cert location for precompiled binaries & telemetry opt-out
  environment.variables = {
    SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
    NIX_SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
    NIX_SENTRY_ENDPOINT = "";
    DETSYS_IDS_TELEMETRY = "disabled";
  };

  # Print a diff when running system updates
  system.activationScripts.diff = ''
    if [[ -e /run/current-system ]]; then
      (
        for i in {1..3}; do
          result=$(${config.nix.package}/bin/nix store diff-closures /run/current-system "$systemConfig" 2>&1)
          if [ $? -eq 0 ]; then
            printf '%s\n' "$result"
            break
          fi
        done
      )
    fi
  '';

  # Improved nix rebuild UX & cleanup timer
  programs.nh = {
    flake = config.users.users.suyef.home + "/.nixos/";
    clean = {
      enable = true;
      extraArgs = "--keep-since 3d --keep 2";
      dates = "daily";
    };
    enable = true;
  };
}
