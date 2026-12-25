{
  pkgs,
  inputs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
  heliumPkg = inputs.helium-flake.packages.${system}.default;
  t3code = llmAgents.t3code.override {
    providerPackages = with llmAgents; [claude-code codex opencode2];
  };
  # Upstream wrapper hard-sets AGENT_BROWSER_EXECUTABLE_PATH to chromium, so wrap the inner binary.
  agentBrowser = pkgs.runCommand "agent-browser-helium" {nativeBuildInputs = [pkgs.makeBinaryWrapper];} ''
    makeWrapper ${llmAgents.agent-browser}/bin/.agent-browser-wrapped $out/bin/agent-browser \
      --set AGENT_BROWSER_EXECUTABLE_PATH ${heliumPkg}/bin/helium
  '';
  horizon-launcher = pkgs.callPackage ../../packages/horizon {};
  rustToolchain = pkgs.rust-bin.stable.latest.default.override {
    extensions = [
      "rust-src"
      "rust-analyzer"
    ];
    targets = [
      "wasm32-unknown-unknown"
    ];
  };
in {
  nixpkgs.overlays = [inputs.rust-overlay.overlays.default];

  programs.fish = {
    enable = true;
    generateCompletions = false;
  };

  # Allow prebuilt dynamic binaries (e.g., Horizon game downloads) to run cleanly on NixOS
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      alsa-lib
      fontconfig
      freetype
      libGL
      libgcc
      libx11
      libxcb
      libxcursor
      libxi
      libxkbcommon
      libxrandr
      openssl
      stdenv.cc.cc
      udev
      vulkan-loader
      wayland
      zlib
    ];
  };

  environment.systemPackages = with pkgs; [
    git
    wget
    kitty
    vis

    signal-desktop

    inputs.nixcord.packages.${pkgs.stdenv.hostPlatform.system}.discord-phoenix-stable-patched

    sops
    tor-browser
    pinentry-qt
    gnupg
    btop
    nvtop
    xdg-desktop-portal

    wl-clipboard-rs
    wl-clip-persist

    brightnessctl
    prismlauncher
    gurk-rs
    foot
    alacritty
    android-tools

    zed-editor

    agentBrowser
    llmAgents.agent-desktop
    llmAgents.codex
    llmAgents.claude-code
    llmAgents.opencode2
    antigravity-cli
    antigravity-acp
    inputs.codex-desktop.packages.${system}.default

    t3code
    t3code.desktop
    herdr
    herdr-core

    clang
    llvm
    gcc

    texliveMedium

    openrocket

    yazi

    # Horizon (Minecraft in Rust) - prebuilt launcher binary (downloads prebuilt game builds)
    horizon-launcher

    # Browsers
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.helium-flake.packages.${pkgs.stdenv.hostPlatform.system}.default

    bun
    rustToolchain
    nodejs # i HATE nodejs!!!
    ffmpeg
    uv
    jdk25
    gh
    
    dioxus-cli

    # not adobe
    photocraft
    filmcraft 
    effectcraft
    lightcraft 
    pdfcraft
    soundcraft
    gridcraft
    wordcraft


    tmux
    mako
    zathura
    flow-control
    helix
  ];
}
