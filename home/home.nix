{pkgs, ...}: let
  vibeCommit = pkgs.writeShellScriptBin "vibe-commit" (builtins.readFile ./config/bin/vibe-commit);
  vibeMerge = pkgs.writeShellScriptBin "vibe-merge" (builtins.readFile ./config/bin/vibe-merge);
in {
  imports = [
    ./nixvim/nvim.nix
    ./fish.nix
    ./folio.nix
    ./hyprland.nix
    ./vicinae.nix
    ./noctalia.nix
    ./agents.nix
    ./zed.nix
    ./voice.nix
  ];

  home = {
    username = "suyef";
    homeDirectory = "/home/suyef";
    shell.enableShellIntegration = true;
    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.cargo/bin"
      "$HOME/.bun/bin"
    ];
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

  home.file."./.config/alacritty" = {
    source = ./config/alacritty;
    recursive = true;
  };

  home.file."./.config/noctalia" = {
    source = ./config/noctalia;
    recursive = true;
  };

  home.packages = with pkgs; [
    git-spice
    vibeCommit
    vibeMerge
    apple-cursor
    hyprcursor
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.warn_timeout = "0";
  };

  programs.git = {
    lfs.enable = true;
    enable = true;
    settings = {
      user = {
        name = "suyef";
        email = "yusefray@proton.me";
      };
      init.defaultBranch = "main";
      safe.directory = "/home/suyef/.nixos";
      alias = {
        dft = "-c diff.external=difft diff";
        dlog = "-c diff.external=difft log -p --ext-diff";
        dshow = "-c diff.external=difft show --ext-diff";
      };
      apply.whitespace = "fix";
      pull.rebase = true;
      push.autoSetupRemote = true;
      "spice.branchCreate".commit = false;
      "spice.shorthand".wtadd = "!${pkgs.writeShellScript "gs-wtadd" ''
        set -euo pipefail
        arg1="''${1:?branch or path required}"
        arg2="''${2-}"
        flag="''${3-}"
        target="''${4-}"

        repo="$(basename "$(git rev-parse --show-toplevel)")"
        wt_root="$HOME/Projects/worktrees/$repo"

        # Support either `gs wtadd <branch>` (auto-placed under ~/Projects/worktrees/<repo>/)
        # or `gs wtadd <path> [branch] [-t [base]]`.
        if [[ "$arg1" == /* || "$arg1" == .* || "$arg1" == */* ]] && [[ -n "$arg2" || -d "$(dirname "$arg1")" ]]; then
          path="$arg1"
          branch="$arg2"
        else
          branch="$arg1"
          slug="''${branch//\//-}"
          path="$wt_root/$slug"
          flag="$arg2"
          target="''${3-}"
        fi

        mkdir -p "$(dirname "$path")"

        if [[ -z $branch ]]; then
          branch=$(gs bco -n --prompt </dev/tty)
          git worktree add "$path" "$branch"
          exit
        fi

        if [[ $flag == -t ]]; then
          base=''${target:-$(git branch --show-current)}
        else
          base=$(gs trunk -n)
        fi

        git worktree add -b "$branch" "$path" "$base"
        gs -C "$path" branch track --base "$base"
        echo "Worktree ready at $path (open via Alt+S in ws)"
      ''} \"$@\"";
    };
  };

  home.sessionVariables = {
    TERMINAL = "kitty";
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  manual.manpages.enable = false;

  home.stateVersion = "26.05";
}
