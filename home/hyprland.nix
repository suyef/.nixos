{ pkgs, lib, config, ... }: {
  # Link individual files so Hypridle and Folio can add their own files.
  xdg.configFile."hypr/hyprland.lua".source = ./config/hypr/hyprland.lua;
  xdg.configFile."hypr/hl.meta.lua".source = ./config/hypr/hl.meta.lua;
  xdg.configFile."hypr/.luarc.json".source = ./config/hypr/.luarc.json;

  xdg.configFile."hypr/permissions.lua".text = ''
    hl.config({ ecosystem = { enforce_permissions = true } })
    for _, binary in ipairs({
        "${lib.getExe pkgs.grim}",
        "${lib.getExe pkgs.hyprpicker}",
        "${lib.getExe' pkgs.wf-recorder "wf-recorder"}",
        "${pkgs.xdg-desktop-portal-hyprland}/libexec/.xdg-desktop-portal-hyprland-wrapped",
    }) do
        local pattern = binary:gsub("([.+])", "[%1]")
        hl.permission({ binary = "^" .. pattern .. "$", type = "screencopy", mode = "allow" })
    end
    hl.permission({ binary = ".*", type = "plugin", mode = "deny" })
  '';

  # hint electron apps to use wayland
  home.sessionVariables.NIXOS_OZONE_WL = "1";

  # ChatGPT Community's launcher otherwise inherits NIXOS_OZONE_WL and
  # forces native Wayland, which triggers compositor crashes on this host.
  # App-specific flags are loaded after that opt-in and override it.
  xdg.configFile."codex-desktop/electron-flags.conf".text = ''
    --ozone-platform=x11
  '';

  # Keep Hyprland first for portals. Electron uses the KDE identity and version
  # to select KWallet 6 for applications started in this session.
  xdg.configFile."uwsm/env-hyprland".text = ''
    export XDG_CURRENT_DESKTOP=Hyprland:KDE
    export KDE_SESSION_VERSION=6
  '';

  # The Hyprland portal checks for an exact match instead of a desktop list.
  xdg.configFile."systemd/user/xdg-desktop-portal-hyprland.service.d/desktop.conf".text = ''
    [Service]
    Environment=XDG_CURRENT_DESKTOP=Hyprland
  '';

  # KDE's XDG autostart entry also matches our secondary desktop identity.
  # Only restore Plasma's saved windows when using a different login session.
  xdg.configFile."systemd/user/app-org.kde.plasma\\x2dfallback\\x2dsession\\x2drestore@autostart.service.d/hyprland.conf".text = ''
    [Unit]
    ConditionEnvironment=!XDG_SESSION_DESKTOP=Hyprland
  '';

  # UWSM advertises KDE and starts its agent. Plain Hyprland needs its own.
  services.hyprpolkitagent.enable = true;
  systemd.user.services.hyprpolkitagent.Unit.ConditionEnvironment = "XDG_CURRENT_DESKTOP=Hyprland";

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "desktop-menu lock";
        before_sleep_cmd = "desktop-menu lock";
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
      };
      listener = [
        {
          timeout = 180;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 300;
          on-timeout = "desktop-menu lock";
        }
        {
          timeout = 330;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })' && brightnessctl -r";
        }
        {
          timeout = 480;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };
  systemd.user.services.hypridle.Unit.ConditionEnvironment = lib.mkForce "HYPRLAND_INSTANCE_SIGNATURE";

  # UWSM and Plasma both start graphical-session.target. Use KDE's own unit
  # so the PAM handoff runs once even when Plasma pulls it in as well.
  xdg.configFile."systemd/user/graphical-session.target.wants/plasma-kwallet-pam.service".source =
    "${pkgs.kdePackages.kwallet-pam}/share/systemd/user/plasma-kwallet-pam.service";

  # UWSM imports the PAM socket and Wayland display during session startup.
  # Keep SSH and GPG waiting until the PAM-started wallet owns its D-Bus name.
  xdg.configFile."systemd/user/plasma-kwallet-pam.service.d/login.conf".text = ''
    [Unit]
    After=wayland-session-waitenv.service
    ConditionEnvironment=PAM_KWALLET5_LOGIN

    [Service]
    Type=oneshot
    ExecStartPost=${lib.getExe' pkgs.glib "gdbus"} wait --session --timeout 5 org.freedesktop.secrets
  '';

  systemd.user.services.wl-clip-persist = {
    Unit = {
      Description = "Persistent clipboard for Wayland";
      ConditionEnvironment = "HYPRLAND_INSTANCE_SIGNATURE";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard regular";
      Restart = "on-failure";
      Type = "simple";
    };
  };
}
