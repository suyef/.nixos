{
  pkgs,
  config,
  ...
}: let
  nixos-auto-update = pkgs.writeShellScriptBin "nixos-auto-update" ''
    set -euo pipefail

    CONFIG_DIR="${config.users.users.suyef.home}/.nixos"
    STATE_FILE="/var/lib/nixos-auto-update/last-update-week"
    CURRENT_WEEK=$(date +%G-%V)

    # Send notification to all logged-in users
    notify_users() {
      local title="$1"
      local message="$2"
      local urgency="''${3:-normal}"

      for user in $(who | awk '{print $1}' | sort -u); do
        uid=$(id -u "$user" 2>/dev/null) || continue
        if [ -S "/run/user/$uid/bus" ]; then
          sudo -u "$user" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
            ${pkgs.libnotify}/bin/notify-send -u "$urgency" "$title" "$message" 2>/dev/null || true
        fi
      done
    }

    # Check if we already updated this week
    if [ -f "$STATE_FILE" ]; then
      LAST_UPDATE_WEEK=$(cat "$STATE_FILE")
      if [ "$CURRENT_WEEK" = "$LAST_UPDATE_WEEK" ]; then
        echo "Already updated this week ($CURRENT_WEEK). Skipping."
        exit 0
      fi
    fi

    cd "$CONFIG_DIR"
    git config --global --add safe.directory "$CONFIG_DIR" 2>/dev/null || true

    # Skip cleanly when offline instead of failing the unit
    if ! git ls-remote --exit-code origin HEAD >/dev/null 2>&1; then
      echo "Remote unreachable (offline?). Will retry on next scheduled run."
      exit 0
    fi

    notify_users "NixOS Auto-Update" "Starting weekly system update..." "low"
    echo "Starting NixOS auto-update for week $CURRENT_WEEK..."

    echo "Fetching remote..."
    git fetch origin

    LOCAL=$(git rev-parse HEAD)
    REMOTE=$(git rev-parse origin/main 2>/dev/null || git rev-parse origin/master 2>/dev/null)

    if [ "$LOCAL" = "$REMOTE" ]; then
      echo "Already up to date with remote."
      mkdir -p "$(dirname "$STATE_FILE")"
      echo "$CURRENT_WEEK" > "$STATE_FILE"
      notify_users "NixOS Auto-Update" "System already up to date." "low"
      exit 0
    fi

    # Check for uncommitted changes - if any, abort (don't want to mess with user's work)
    if ! git diff --quiet || ! git diff --cached --quiet; then
      echo "Uncommitted changes detected. Skipping auto-update to avoid conflicts."
      notify_users "NixOS Auto-Update" "Skipped: uncommitted changes in config repo." "normal"
      exit 0
    fi

    # Pull changes
    echo "Pulling latest changes..."
    if ! git pull --ff-only origin main 2>/dev/null && ! git pull --ff-only origin master 2>/dev/null; then
      echo "Pull failed (likely conflicts or non-fast-forward). Skipping."
      notify_users "NixOS Auto-Update" "Failed: could not pull changes (conflicts?)." "critical"
      exit 1
    fi

    echo "Applying configuration for next boot..."
    HOSTNAME=$(${pkgs.hostname}/bin/hostname)

    MAX_RETRIES=3
    RETRY_DELAY=60
    REBUILD_SUCCESS=false

    for i in $(seq 1 $MAX_RETRIES); do
      echo "Attempt $i of $MAX_RETRIES..."
      if /run/current-system/sw/bin/nixos-rebuild boot --flake "$CONFIG_DIR#$HOSTNAME"; then
        REBUILD_SUCCESS=true
        break
      else
        if [ $i -lt $MAX_RETRIES ]; then
          echo "Rebuild failed, waiting $RETRY_DELAY seconds before retry..."
          sleep $RETRY_DELAY
        fi
      fi
    done

    if [ "$REBUILD_SUCCESS" = true ]; then
      mkdir -p "$(dirname "$STATE_FILE")"
      echo "$CURRENT_WEEK" > "$STATE_FILE"
      notify_users "NixOS Auto-Update" "Update complete! Changes will apply on next reboot." "normal"
      echo "Update successful! Configuration will be applied on next boot."
    else
      notify_users "NixOS Auto-Update" "Failed to apply configuration." "critical"
      echo "Failed to apply configuration."
      exit 1
    fi
  '';
in {
  systemd.timers.nixos-auto-update = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
      RandomizedDelaySec = "15min";
    };
  };

  systemd.services.nixos-auto-update = {
    description = "NixOS Weekly Auto-Update";
    after = [
      "network-online.target"
      "nixos-upgrade.service"
      "nix-daemon.service"
    ];
    wants = ["network-online.target"];
    conflicts = ["nixos-upgrade.service"];
    path = [
      pkgs.gitMinimal
      pkgs.sudo-rs
      pkgs.gawk
      pkgs.uutils-coreutils-noprefix
    ];
    restartIfChanged = false;
    reloadIfChanged = false;
    stopIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${nixos-auto-update}/bin/nixos-auto-update";
      StateDirectory = "nixos-auto-update";
      User = "root";
      TimeoutStartSec = "30min";
    };
  };
}
