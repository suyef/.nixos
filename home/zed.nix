{...}: {
  programs.zed-editor = {
    enable = true;
    package = null;
    extensions = [
      "nix"
    ];
    userSettings = {
      icon_theme = "Zed (Default)";
      vim_mode = true;
      ui_font_size = 16;
      buffer_font_size = 15;
      theme = {
        mode = "system";
        light = "Ayu Light";
        dark = "Ayu Dark";
      };
      use_smartcase_search = true;
      close_on_file_delete = true;
      diagnostics.inline.enabled = true;
      git = {
        inline_blame.location = "status_bar";
        worktree_directory = "~/Projects/worktrees";
      };
      project_panel.dock = "left";
      agent = {
        dock = "right";
        enable_feedback = false;
        show_turn_stats = true;
        sandbox_permissions.allow_unsandboxed = true;
        tool_permissions = {
          default = "allow";
          tools.terminal = {
            default = "allow";
            always_confirm = [
              {pattern = ''git\s+push(\s|$)'';}
              {pattern = ''gh\s+pr\s+(create|edit|merge|close)(\s|$)'';}
              {pattern = ''gh\s+release(\s|$)'';}
              {pattern = ''glab\s+mr\s+(create|update|merge|close)(\s|$)'';}
              {pattern = ''terraform\s+(apply|destroy|import)(\s|$)'';}
              {pattern = ''nh\s+os\s+(switch|boot)(\s|$)'';}
              {pattern = ''nixos-rebuild(\s|$)'';}
            ];
          };
        };
      };
      edit_predictions.allow_data_collection = "no";
      telemetry = {
        diagnostics = false;
        metrics = false;
        anthropic_retention = false;
      };
      agent_servers = {
        "codex-acp".type = "registry";
        "claude-acp".type = "registry";
        opencode.type = "registry";
        Antigravity = {
          type = "custom";
          command = "agy";
          args = ["acp"];
        };
      };
      lsp."rust-analyzer".initialization_options.check.command = "clippy";
      languages.Nix = {
        format_on_save = "on";
        formatter.external = {
          command = "alejandra";
          arguments = [
            "--quiet"
            "-"
          ];
        };
      };
    };
    userKeymaps = let
      shared = {
        "space g c" = "git::Diff";
        "space g g" = "git_panel::ToggleFocus";
        "space i t" = "multi_workspace::FocusWorkspaceSidebar";
        "space i a" = "agent::ToggleFocus";
        "space i c" = [
          "workspace::ActivatePane"
          0
        ];
      };
      terminalShared = {
        "ctrl-space" = null;
        "ctrl-space g c" = "git::Diff";
        "ctrl-space g g" = "git_panel::ToggleFocus";
        "ctrl-space i t" = "multi_workspace::FocusWorkspaceSidebar";
        "ctrl-space i a" = "agent::ToggleFocus";
        "ctrl-space i c" = [
          "workspace::ActivatePane"
          0
        ];
      };
      bufferLocal = {
        "space e" = "pane::RevealInProjectPanel";
        "space c" = "workspace::CopyPath";
        "space shift-c" = "editor::CopyFileLocation";
      };
      agentOrEditor =
        "(AgentPanel || ThreadsSidebar || ThreadHistory || ThreadSwitcher || AcpThread)"
        + " && !Terminal && (!(Editor) || vim_mode == normal || vim_mode == visual) && !menu";
    in [
      {
        context = "(vim_mode == normal || vim_mode == visual) && !menu";
        bindings = {
          space = null;
        };
      }
      {
        context = "Editor && (vim_mode == normal || vim_mode == visual) && !menu";
        bindings = bufferLocal // shared;
      }
      {
        context = "EmptyPane && !menu";
        bindings = {
          "space e" = "pane::RevealInProjectPanel";
        };
      }
      {
        context = agentOrEditor;
        bindings = shared // {space = null;};
      }
      {
        context = "Terminal";
        bindings = terminalShared;
      }
    ];
  };
}
