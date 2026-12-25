{ pkgs, lib, config, ... }: {
  xdg.configFile."fish/functions" = {
    source = ./config/fish/functions;
    recursive = true;
  };

  programs = {
    fish = {
      enable = true;
      generateCompletions = false;
      plugins = map (name: { inherit name; src = pkgs.fishPlugins.${name}.src; })
        [ "done" "sponge" "fzf-fish" "nvm" ];
      interactiveShellInit = lib.mkAfter ''
        set fish_greeting
        source ${./config/fish/interactive.fish}
      '';
      shellAliases = {
        shutdown = "systemctl poweroff";
        reboot = "systemctl reboot";
        build = "nh os switch";
        ll = "eza -la --git";
        tree = "eza --tree";
      };
      completions = {
        vibe-merge = ''
          function __vibe_merge_worktrees
            set -l root (git rev-parse --show-toplevel 2>/dev/null); or return
            git worktree list --porcelain 2>/dev/null | awk -v root="$root" '
              /^worktree / { path = substr($0, 10); branch = "" }
              /^branch refs\/heads\// { branch = substr($0, 19) }
              /^$/ { if (path != "" && path != root && branch != "") print branch; path = ""; branch = "" }
              END { if (path != "" && path != root && branch != "") print branch }
            '
          end
          complete -c vibe-merge -f -a "(__vibe_merge_worktrees)"
        '';
      };
    };
    starship = {
      # Keep Starship available while using Folio's mode-aware prompt.
      enableFishIntegration = false;
      enable = true;
      settings = {
      aws.disabled = true;
      buf.symbol = " ";
      c.symbol = " ";
      cmd_duration = {
        disabled = false;
        format = "took [$duration]($style)";
        min_time = 2000;
      };
      conda.symbol = " ";
      crystal.symbol = " ";
      dart.symbol = " ";
      directory = {
        read_only = " 󰌾";
        style = "purple";
        truncate_to_repo = true;
        truncation_length = 0;
        truncation_symbol = "repo: ";
      };
      docker_context.symbol = " ";
      elixir.symbol = " ";
      elm.symbol = " ";
      fennel.symbol = " ";
      fossil_branch.symbol = " ";
      git_branch.symbol = " ";
      golang.symbol = " ";
      guix_shell.symbol = " ";
      haskell.symbol = " ";
      haxe.symbol = " ";
      hg_branch.symbol = " ";
      hostname = {
        disabled = false;
        format = "[$hostname]($style) in ";
        ssh_only = true;
        ssh_symbol = " ";
        style = "bold dimmed red";
      };
      java.symbol = " ";
      julia.symbol = " ";
      kotlin.symbol = " ";
      lua.symbol = " ";
      memory_usage.symbol = "󰍛 ";
      meson.symbol = "󰔷 ";
      nim.symbol = "󰆥 ";
      nix_shell.symbol = " ";
      nodejs.symbol = " ";
      ocaml.symbol = " ";
      package.symbol = "󰏗 ";
      perl.symbol = " ";
      php.symbol = " ";
      pijul_channel.symbol = " ";
      python.symbol = " ";
      rlang.symbol = "󰟔 ";
      ruby.symbol = " ";
      rust.symbol = " ";
      scala.symbol = " ";
      scan_timeout = 10;
      status = {
        disabled = false;
        map_symbol = true;
      };
      sudo.disabled = false;
      swift.symbol = " ";
      username = {
        format = " [$user]($style)@";
        show_always = false;
        style_root = "bold red";
        style_user = "bold red";
      };
      zig.symbol = " ";
      };
    };

    eza = {
      enable = true;
      enableFishIntegration = true;
      extraOptions = [
        "-al"
        "--icons"
      ];
    };
    zoxide = {
      enable = true;
      enableFishIntegration = true;
      options = ["--cmd cd"];
    };
    fzf = {
      enable = true;
      enableFishIntegration = false; # fzf.fish provides the bindings.
    };
    ripgrep = {
      enable = true;
    };
    nix-your-shell = {
      enable = true;
      enableFishIntegration = true;
    };
    #kitty.enable = true;
    #neovim.enable = true;
  };
}
