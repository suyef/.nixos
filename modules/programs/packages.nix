{
  pkgs,
  inputs,
  ...
}: let
  horizon-launcher = pkgs.callPackage ../../packages/horizon {};
in {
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

    (discord.override {
      withOpenASAR = true;
    })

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

    codex
    claude-code
    antigravity-cli
    inputs.codex-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default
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
    rustup
    nodejs # i HATE nodejs!!!
    ffmpeg
    uv
    jdk25
    gh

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
