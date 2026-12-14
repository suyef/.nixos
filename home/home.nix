{ pkgs, inputs, ... }: {
  imports = [
    ./nixvim/nvim.nix
    ./fish.nix
    ./hyprland.nix
    ./vicinae.nix
    ./noctalia.nix
    #./stylix.nix
  ];

  home = {
    username = "suyef";
    homeDirectory = "/home/suyef";
    shell.enableShellIntegration = true;
  };

  services = {
    ssh-agent.enable = true;
    gpg-agent = {
      enable = true;
      pinentry.package = pkgs.pinentry-qt;
      extraConfig = "allow-preset-passphrase";
    };
  };

  # Pinentry remembers a key in KWallet when "Save passphrase" is selected.
  # Warm the agent from those entries only; hardware keys keep their own PIN policy.
  systemd.user.services.gpg-wallet-unlock = {
    Unit = {
      Description = "Unlock remembered GPG keys from KWallet";
      After = ["plasma-kwallet-pam.service"];
      PartOf = ["graphical-session.target"];
    };
    Install.WantedBy = ["graphical-session.target"];
    Service = {
      Type = "exec";
      ExecStart = pkgs.writeShellScript "gpg-wallet-unlock" ''
        set -eu -o pipefail
        ${pkgs.lib.getExe' pkgs.glib "gdbus"} wait --session --timeout 30 org.freedesktop.secrets
        ${pkgs.gnupg}/bin/gpg-connect-agent 'KEYINFO --list' /bye |
          ${pkgs.gawk}/bin/awk '$1 == "S" && $2 == "KEYINFO" && $4 == "D" && $7 != "1" && $8 == "P" {print $3}' |
          while IFS= read -r grip; do
            if passphrase=$(${pkgs.libsecret}/bin/secret-tool lookup stored-by 'GnuPG Pinentry' keygrip "n/$grip"); then
              printf '%s\n' "$passphrase" | ${pkgs.gnupg}/libexec/gpg-preset-passphrase --preset "$grip"
              unset passphrase
            fi
          done
      '';
    };
  };

  systemd.user.services.ssh-add = {
    Unit = {
      Description = "Load the SSH key using KWallet";
      ConditionPathExists = "%h/.ssh/id_ed25519";
      Requires = ["ssh-agent.service"];
      After = ["ssh-agent.service" "plasma-kwallet-pam.service"];
      PartOf = ["graphical-session.target"];
    };
    Install.WantedBy = ["graphical-session.target"];
    Service = {
      Type = "exec";
      Environment = [
        "SSH_AUTH_SOCK=%t/ssh-agent"
        "SSH_ASKPASS=${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass"
        "SSH_ASKPASS_REQUIRE=force"
      ];
      ExecStart = "${pkgs.openssh}/bin/ssh-add %h/.ssh/id_ed25519";
    };
  };

  home.file."~/.config/hypr" = {
     source = ./config/hypr;
     recursive = true;
     force = true;
  };

  home.file."./.config/alacritty" = {
    source = ./config/alacritty;
    recursive = true;
  };

  home.file."./.config/noctalia" = {
    source = ./config/noctalia;
    recursive = true;
  };

  home.file."Pictures/wallpapers" = {
    source = ./config/wallpapers;
    recursive = true;
  };

  #programs.neovim.enable = true;
  home.packages = with pkgs; [
    opencode
    apple-cursor
    hyprcursor
    waybar
    eww
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
  
  programs.home-manager.enable = true;
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "suyef";
        email = "yusefray@proton.me";
      };
      extraConfig = {
        init.defaultBranch = "main";
        safe.directory = "/home/suyef/.nixos";
      };
    };
  };

  home.sessionVariables = {
    TERMINAL = "alacritty";
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  home.stateVersion = "26.05";
}
