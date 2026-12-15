# Prebuilt Horizon launcher binary from official GitHub releases.
# The launcher downloads prebuilt game builds directly; programs.nix-ld provides
# the runtime libraries needed by those downloaded game binaries on NixOS.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  jdk25,
  alsa-lib,
  udev,
  fontconfig,
  freetype,
  libxkbcommon,
  wayland,
  vulkan-loader,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxrandr,
  libxi,
}: let
  version = "0.2.110";

  runtimeLibs = [
    alsa-lib
    udev
    fontconfig
    freetype
    libxkbcommon
    wayland
    vulkan-loader
    libGL
    libx11
    libxcb
    libxcursor
    libxrandr
    libxi
  ];
in
  stdenv.mkDerivation {
    pname = "horizon-launcher";
    inherit version;

    src = fetchurl {
      url = "https://github.com/horizon-rust/horizon/releases/download/launcher%40${version}/horizon-launcher-linux-x86_64.tar.gz";
      hash = "sha256-HVtCveX4vzYY4XnvcY9Qoe7qYRRFGdE8+M4OBjdQ0Ks=";
    };

    sourceRoot = ".";

    nativeBuildInputs = [
      autoPatchelfHook
      makeWrapper
      copyDesktopItems
    ];

    buildInputs = [
      stdenv.cc.cc.lib
      libxkbcommon
      libxcb
      udev
    ];

    desktopItems = [
      (makeDesktopItem {
        name = "horizon-launcher";
        desktopName = "Horizon Launcher";
        comment = "Launcher for Horizon (Minecraft in Rust)";
        exec = "horizon-launcher";
        categories = ["Game"];
      })
    ];

    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 horizon-launcher $out/bin/horizon-launcher
      runHook postInstall
    '';

    postFixup = ''
      wrapProgram $out/bin/horizon-launcher \
        --set HORIZON_LAUNCHER_NO_SELF_UPDATE 1 \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}:/run/opengl-driver/lib" \
        --prefix PATH : "${lib.makeBinPath [jdk25]}"
    '';

    meta = {
      description = "Prebuilt launcher for Horizon (Minecraft rewritten in Rust)";
      homepage = "https://github.com/horizon-rust/horizon";
      license = lib.licenses.lgpl3Plus;
      mainProgram = "horizon-launcher";
      platforms = ["x86_64-linux"];
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
