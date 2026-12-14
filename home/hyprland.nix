{ pkgs, lib, config, inputs, ... }:
{
  #imports = [ inputs.hyprland.homeModules.default ];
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

  # KDE's XDG autostart entry also matches our secondary desktop identity.
  # Only restore Plasma's saved windows when using a different login session.
  xdg.configFile."systemd/user/app-org.kde.plasma\\x2dfallback\\x2dsession\\x2drestore@autostart.service.d/hyprland.conf".text = ''
    [Unit]
    ConditionEnvironment=!XDG_SESSION_DESKTOP=Hyprland
  '';

#disable these to make room for noctalia

 # services.awww.enable = true;
 # programs.swaylock.enable = true;

 # services.mako.enable = true;

 # programs.waybar = {
 #   enable = true;
 #   systemd = {
 #     enable = true;
 #     target = "hyprland-session.target";
 #   };
 # };
  


  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "noctalia msg session lock";
        before_sleep_cmd = "noctalia msg session lock";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        {
          timeout = 180;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 300;
          on-timeout = "swaylock";
        }
        {
          timeout = 330;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on && brightnessctl -r";
        }
        {
          timeout = 480;
            on-timeout = "systemctl suspend";
        }
      ];
    };
  };
  systemd.user.services.hypridle = {
    Unit = {
      PartOf = lib.mkForce ["hyprland-session.target"];
      After = lib.mkForce ["hyprland-session.target"];
    };
    Install.WantedBy = lib.mkForce ["hyprland-session.target"];
  };
  # UWSM and Plasma both start graphical-session.target. Use KDE's own unit
  # so the PAM handoff runs once even when Plasma pulls it in as well.
  xdg.configFile."systemd/user/graphical-session.target.wants/plasma-kwallet-pam.service".source =
    "${pkgs.kdePackages.kwallet-pam}/share/systemd/user/plasma-kwallet-pam.service";
  systemd.user.services.wl-clip-persist = {
    Unit = {
      Description = "Persistent clipboard for Wayland";
      PartOf = ["hyprland-session.target"];
      After = ["hyprland-session.target"];
    };
    Install = {
      WantedBy = ["hyprland-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard regular";
      Restart = "on-failure";
      Type = "simple";
    };
  };
}
