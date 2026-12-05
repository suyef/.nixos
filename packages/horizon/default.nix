# Horizon (Minecraft: Java Edition 26.3 rewritten in Rust), built from the `horizon` flake input.
# https://github.com/horizon-rust/horizon
#
# - launcher: the launcher, with self-update off so nothing replaces this build.
# - game: horizon-client, horizon-ctl, horizon-prepare and horizon-server. The launcher installs
#   prebuilt game builds from GitHub; to play this one, use Versions -> "Import a game build…"
#   and pick /run/current-system/sw/bin/horizon-client.
{
  lib,
  rustPlatform,
  src,
  pkg-config,
  makeWrapper,
  patchelf,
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
  # Horizon's own Azure app ID (public, not a secret; docs/microsoft-account.md). Release builds
  # get it from CI; this is the value embedded in the official launcher 0.2.37. "" = no sign-in.
  msaClientId ? "331e08f8-172d-43b9-835a-3108c2fcdbf3",
}: let
  version = "unstable-${src.lastModifiedDate or "0"}-${src.shortRev or "dirty"}";

  libs = [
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
  # Graphics libraries are opened at run time, so they go on the search path, with the drivers.
  runtimePath = "${lib.makeLibraryPath libs}:/run/opengl-driver/lib";

  common = {
    inherit version src;
    nativeBuildInputs = [pkg-config makeWrapper patchelf];
    buildInputs = libs;
    # The test suites need prepared game resources and network access.
    doCheck = false;
  };

  game = rustPlatform.buildRustPackage (common
    // {
      pname = "horizon";
      cargoLock.lockFile = "${src}/Cargo.lock";
      # Nix source archives omit .git; supply the pinned identity to the mod host.
      HORIZON_GAME_BUILD_ID = src.rev or version;
      # As .github/workflows/game-build.yml builds a release.
      cargoBuildFlags = [
        "-p" "horizon-official" "--bin" "horizon-official"
        "-p" "horizon-client-lib" "--bin" "horizon-ctl"
        "-p" "horizon-prepare" "--bin" "horizon-prepare"
        "-p" "horizon-server" "--bin" "horizon-server"
      ];
      # Match upstream's release workflow: the official executable includes
      # Horizon's integrations and is distributed under the horizon-client name.
      postInstall = ''
        mv "$out/bin/horizon-official" "$out/bin/horizon-client"
      '';
      # After fixup's rpath shrinking: the launcher copies horizon-client into its own folder
      # when it is imported, so the client must find its libraries without a wrapper.
      postFixup = ''
        for bin in horizon-client horizon-server; do
          patchelf --add-rpath "${runtimePath}" "$out/bin/$bin"
        done
      '';
      meta = {
        description = "Minecraft: Java Edition 26.3 rewritten in Rust (game, built from source)";
        homepage = "https://github.com/horizon-rust/horizon";
        license = lib.licenses.lgpl3Plus;
        mainProgram = "horizon-client";
        platforms = ["x86_64-linux"];
      };
    });

  launcher = rustPlatform.buildRustPackage (common
    // {
      pname = "horizon-launcher";
      cargoRoot = "launcher";
      buildAndTestSubdir = "launcher";
      cargoLock.lockFile = "${src}/launcher/Cargo.lock";
      HORIZON_MSA_CLIENT_ID = msaClientId;
      postInstall = ''
        install -Dm644 packaging/linux/horizon-launcher.desktop -t $out/share/applications
        mkdir -p $out/share/icons
        cp -r packaging/icons/hicolor $out/share/icons/
      '';
      postFixup = ''
        wrapProgram $out/bin/horizon-launcher \
          --set HORIZON_LAUNCHER_NO_SELF_UPDATE 1 \
          --prefix LD_LIBRARY_PATH : "${runtimePath}" \
          --prefix PATH : "${lib.makeBinPath [jdk25]}"
      '';
      meta = {
        description = "Launcher for Horizon, Minecraft: Java Edition 26.3 rewritten in Rust";
        homepage = "https://github.com/horizon-rust/horizon";
        license = lib.licenses.lgpl3Plus;
        mainProgram = "horizon-launcher";
        platforms = ["x86_64-linux"];
      };
    });
in {
  inherit game launcher;
}
