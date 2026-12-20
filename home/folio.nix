{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Keep the selected palette writable, while Home Manager owns the palettes
  # and every application link. "scheme" only changes this one symlink.
  current = "${config.xdg.configHome}/dotfiles/current";
  themed = name: config.lib.file.mkOutOfStoreSymlink "${current}/${name}";
  scripts =
    map (name: pkgs.writeShellScriptBin name (builtins.readFile (./config/bin + "/${name}")))
      [
        "brightness"
        "desktop-menu"
        "file-manager"
        "focus-mode"
        "record-window"
        "region-shot"
        "scheme"
      ];
in
{
  home.packages =
    scripts
    ++ (with pkgs; [
      quickshell
      qt6Packages.qt6ct
      swaylock
      hyprland-guiutils
      grim
      slurp
      satty
      hyprpicker
      wf-recorder
      wtype
      jq
      curl
      libnotify
      playerctl
      pavucontrol
      networkmanagerapplet
      blueman
      ddcutil
      adw-gtk3
      papirus-icon-theme
      adwaita-icon-theme
      glib.bin
      gsettings-desktop-schemas
      difftastic
      lazygit
      fd
      bat
      (writeScriptBin "ws" ''
        #!${python3}/bin/python3
        ${builtins.readFile ./config/bin/ws.py}
      '')
    ]);

  xdg.configFile = {
    "quickshell/folio" = {
      source = ./config/quickshell/folio;
      recursive = true;
    };
    "kitty" = {
      source = ./config/kitty;
      recursive = true;
    };
    "tmux" = {
      source = ./config/tmux;
      recursive = true;
    };
    "helix/config.toml".source = ./config/helix/config.toml;
    "ws/config.toml".source = ./config/ws/config.toml;
    "lazygit/config.yml".source = ./config/lazygit/config.yml;
    "satty/config.toml".source = ./config/satty/config.toml;
    "gtk-3.0/settings.ini".source = ./config/gtk-3.0/settings.ini;
    "gtk-4.0/settings.ini".source = ./config/gtk-4.0/settings.ini;
    "fontconfig/conf.d/52-default-fonts.conf".source = ./config/fontconfig/conf.d/52-default-fonts.conf;
    "xdg-desktop-portal-termfilechooser/config".source =
      ./config/xdg-desktop-portal-termfilechooser/config;
    "xdg-desktop-portal-termfilechooser/yazi-wrapper.sh".source =
      "${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh";

    "dotfiles/schemes".source = ./config/schemes;
    "dotfiles/lock".source = themed "lock";
    "hypr/theme.lua".source = themed "hypr.lua";
    "quickshell/folio/colors.json".source = themed "colors.json";
    "gtk-3.0/gtk.css".source = themed "gtk3.css";
    "gtk-4.0/gtk.css".source = themed "gtk4.css";
    "kitty/current-theme.conf".source = themed "kitty.conf";
    "tmux/theme.conf".source = themed "tmux.conf";
    "helix/themes/generated.toml".source = themed "helix.toml";
  };
  xdg.dataFile."icons/Folio".source = themed "icons/Folio";
  xdg.dataFile."fonts/folio".source = ./config/fonts;
  home.sessionVariables.FZF_DEFAULT_OPTS_FILE = "${current}/fzf";

  home.activation.folioScheme = lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "linkGeneration" ] ''
    if [ ! -e "${current}" ]; then
      run ln -sfnT schemes/mono "${current}"
    fi
  '';

  # Hyprland starts graphical-session.target directly or through UWSM.
  # Plasma starts it too, so only run these services in a Hyprland session.
  services.cliphist = {
    enable = true;
    clipboardPackage = pkgs.wl-clipboard-rs;
    allowImages = false; # One unfiltered watcher, as in the source config.
  };
  systemd.user.services = {
    cliphist.Unit.ConditionEnvironment = "HYPRLAND_INSTANCE_SIGNATURE";
    desktop-shell = {
      Unit = {
        Description = "Folio desktop shell";
        Conflicts = [ "noctalia.service" ];
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        ConditionEnvironment = "HYPRLAND_INSTANCE_SIGNATURE";
      };
      Service = {
        ExecStartPre = "${pkgs.runtimeShell} ${./config/bin/scheme} --gtk";
        ExecStart = "${lib.getExe pkgs.quickshell} -c folio --no-duplicate";
        Environment = "QS_ICON_THEME=Folio";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
