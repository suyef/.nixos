{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};

  claudeManagedDefaults = pkgs.writeText "claude-managed-defaults.json" (builtins.toJSON {
    attribution = {
      commit = "";
      pr = "";
    };
    autoMemoryEnabled = false;
    permissions.ask = [
      "Bash(git push)"
      "Bash(git push:*)"
      "Bash(gh pr create:*)"
      "Bash(gh pr edit:*)"
      "Bash(gh pr merge:*)"
      "Bash(gh pr close:*)"
      "Bash(gh release:*)"
      "Bash(glab mr create:*)"
      "Bash(glab mr update:*)"
      "Bash(glab mr merge:*)"
      "Bash(glab mr close:*)"
      "Bash(terraform apply:*)"
      "Bash(terraform destroy:*)"
      "Bash(terraform import:*)"
      "Bash(nh os switch:*)"
      "Bash(nh os boot:*)"
      "Bash(nixos-rebuild:*)"
    ];
  });

  codexGuardrails = ''
    # Managed by Home Manager (~/.nixos/home/agents.nix).
    # Prompts on shared/remote/system-mutating commands while leaving local dev frictionless.
    prefix_rule(pattern = ["git", "push"], decision = "prompt", justification = "Confirm before pushing to a remote")
    prefix_rule(pattern = ["gh", "pr", "create"], decision = "prompt", justification = "Confirm before creating a PR")
    prefix_rule(pattern = ["gh", "pr", "edit"], decision = "prompt", justification = "Confirm before editing a PR")
    prefix_rule(pattern = ["gh", "pr", "merge"], decision = "prompt", justification = "Confirm before merging a PR")
    prefix_rule(pattern = ["gh", "pr", "close"], decision = "prompt", justification = "Confirm before closing a PR")
    prefix_rule(pattern = ["gh", "release"], decision = "prompt", justification = "Confirm before modifying a release")
    prefix_rule(pattern = ["glab", "mr", "create"], decision = "prompt", justification = "Confirm before creating an MR")
    prefix_rule(pattern = ["glab", "mr", "update"], decision = "prompt", justification = "Confirm before updating an MR")
    prefix_rule(pattern = ["glab", "mr", "merge"], decision = "prompt", justification = "Confirm before merging an MR")
    prefix_rule(pattern = ["glab", "mr", "close"], decision = "prompt", justification = "Confirm before closing an MR")
    prefix_rule(pattern = ["terraform", "apply"], decision = "prompt", justification = "Confirm before terraform apply")
    prefix_rule(pattern = ["terraform", "destroy"], decision = "prompt", justification = "Confirm before terraform destroy")
    prefix_rule(pattern = ["terraform", "import"], decision = "prompt", justification = "Confirm before terraform import")
    prefix_rule(pattern = ["nh", "os", "switch"], decision = "prompt", justification = "Never rebuild NixOS unless prompted")
    prefix_rule(pattern = ["nh", "os", "boot"], decision = "prompt", justification = "Never rebuild NixOS unless prompted")
    prefix_rule(pattern = ["nixos-rebuild"], decision = "prompt", justification = "Never rebuild NixOS unless prompted")
  '';
in {
  imports = [inputs.agent-skills.homeManagerModules.default];

  # T3 Code writes t3code.service itself, so disable telemetry via drop-in.
  xdg.configFile."systemd/user/t3code.service.d/telemetry.conf".text = ''
    [Service]
    Environment=T3CODE_TELEMETRY_ENABLED=false
  '';

  home.sessionVariables = {
    OPENCODE_EXPERIMENTAL = "1";
    OPENCODE_EXPERIMENTAL_PLAN_MODE = "1";
  };

  # Single source of truth for global agent instructions across harnesses.
  home.file = {
    ".claude/CLAUDE.md" = {
      source = ./config/agents/AGENTS.md;
      force = true;
    };
    ".codex/AGENTS.md" = {
      source = ./config/agents/AGENTS.md;
      force = true;
    };
    ".gemini/config/AGENTS.md" = {
      source = ./config/agents/AGENTS.md;
      force = true;
    };
    ".codex/rules/10-guardrails.rules".text = codexGuardrails;
  };

  # Preserve live ~/.claude/settings.json (herdr hooks, plugins, theme) while enforcing guardrails.
  home.activation.claudeGuardrails = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settings="$HOME/.claude/settings.json"
    mkdir -p "$HOME/.claude"
    [ -s "$settings" ] || echo '{}' > "$settings"
    tmp="$(${pkgs.coreutils}/bin/mktemp)"
    ${pkgs.jq}/bin/jq -s '
      .[0] as $cur | .[1] as $managed |
      ($cur * {
        attribution: $managed.attribution,
        autoMemoryEnabled: $managed.autoMemoryEnabled,
        permissions: (($cur.permissions // {}) + {
          ask: ((($cur.permissions.ask // []) + $managed.permissions.ask) | unique)
        })
      })
    ' "$settings" ${claudeManagedDefaults} > "$tmp"
    ${pkgs.coreutils}/bin/mv "$tmp" "$settings"
  '';

  programs.agent-skills = {
    enable = true;
    sources = {
      agent-browser = {
        path = llmAgents.agent-browser.src;
        subdir = "skills";
      };
      agent-desktop = {
        path = llmAgents.agent-desktop.src;
        subdir = "skills";
      };
      pstack = {
        path = pkgs.applyPatches {
          name = "pstack-local-swarm";
          src = inputs.cursor-plugins;
          patches = [./config/agents/pstack-local-swarm.patch];
          postPatch = ''
            grep -rlF '~/.cursor/rules/pstack-models.mdc' pstack | while read -r f; do
              substituteInPlace "$f" --replace-fail '~/.cursor/rules/pstack-models.mdc' '~/.config/pstack-models.mdc'
            done
            # Cursor model slugs are not valid model ids for Claude Code's API.
            substituteInPlace pstack/agents/poteto-agent.md \
              --replace-fail 'model: claude-opus-5-5-xhigh-fast' 'model: inherit'
          '';
        };
        subdir = "pstack/skills";
        subagentsSubdir = "pstack/agents";
      };
      cursor-team-kit = {
        path = inputs.cursor-plugins;
        subdir = "cursor-team-kit/skills";
      };
      anthropic = {
        path = inputs.anthropic-skills;
        subdir = "skills";
      };
      rea = {
        path = inputs.rea-skills;
        subdir = "skills/rea-core";
      };
      local = {
        path = ./config/agents/local;
        subdir = "skills";
        subagentsSubdir = "agents";
      };
    };

    skills.enable = [
      "agent-browser"
      "agent-desktop"
      "agent-desktop-linux"
      "frontend-design"
      "deslop"
      "control-cli"
      "control-ui"
      "reverse-engineer-anything"
      "socratic-tutor"
    ];
    skills.enableAll = ["pstack"];
    subagents.enableAll = ["pstack" "local"];

    # Claude Code and OpenCode scan ~/.claude/{skills,agents}.
    # Codex loads ~/.codex/skills.
    # Antigravity discovers global skills in ~/.gemini/config/skills without
    # disturbing manually installed ~/.agents/skills entries.
    targets = {
      claude.enable = true;
      codex.enable = true;
      antigravity = {
        enable = true;
        dest = "$HOME/.gemini/config/skills";
        structure = "symlink-tree";
      };
    };
  };

  programs.opencode = {
    enable = true;
    package = null;
    context = ./config/agents/AGENTS.md;
    agents.git-detective = ./config/agents/local/agents/git-detective.md;
    settings = {
      permission = {
        "*" = "allow";
        external_directory = "allow";
        bash = {
          "*" = "allow";
          "git push" = "ask";
          "git push *" = "ask";
          "gh pr create *" = "ask";
          "gh pr edit *" = "ask";
          "gh pr merge *" = "ask";
          "gh pr close *" = "ask";
          "gh release *" = "ask";
          "glab mr create *" = "ask";
          "glab mr update *" = "ask";
          "glab mr merge *" = "ask";
          "glab mr close *" = "ask";
          "terraform apply*" = "ask";
          "terraform destroy*" = "ask";
          "terraform import*" = "ask";
          "nh os switch*" = "ask";
          "nh os boot*" = "ask";
          "nixos-rebuild*" = "ask";
        };
      };
      lsp.rust = {
        command = ["rust-analyzer"];
        initialization.rust-analyzer.check.command = "clippy";
      };
    };
  };
}
