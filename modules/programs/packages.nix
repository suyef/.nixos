{
  pkgs,
  inputs,
  lib,
  ...
}: let
  rsworktree = pkgs.rustPlatform.buildRustPackage rec {
    pname = "rsworktree";
    version = "0.7.1";

    src = pkgs.fetchCrate {
      inherit pname version;
      hash = "sha256-tvgvbOlZvg24WoiC4EPgvqaPizNd/Ir68QQpYjWQZgk=";
    };

    cargoHash = "sha256-PJrl8JghJ69+FbtSVKibiJYFaQQ3PV9+eU7N9nX/TxA=";

    # Tests require git and network access
    doCheck = false;

    nativeBuildInputs = [pkgs.pkg-config];
    buildInputs = [pkgs.openssl];
  };

  horizon = pkgs.callPackage ../../packages/horizon {src = inputs.horizon;};
in {
  programs = {};

  programs.fish.enable = true;

  environment.systemPackages = with pkgs; [
    git
    wget
    kitty
    vis

    signal-desktop
    #nheko

    (discord.override {
      withOpenASAR = true;
    })

    sops
    tor-browser
    pinentry-qt
    gnupg
    btop
    nvtopPackages.full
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

    texliveFull

    openrocket
    # freecad

    yazi

    # minecraft in rust, built from source
    horizon.launcher
    horizon.game

    # the browser
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default

    inputs.helium-flake.packages.${pkgs.stdenv.hostPlatform.system}.default

    bun
    rustup
    nodejs # i HATE nodejs!!! 
    ffmpeg
    uv
    jdk
    #python3
    gh

    darktable

    foot
    tmux
    mako
    zathura
    flow-control
    helix

    #bloat
    jay
    labwc 
    sway 
  ];
}
