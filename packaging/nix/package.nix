# Roulibrr built from source: the NativeBle and RoadRouter libraries, then the Godot "Linux" export
# (godot-overlay's mkGodot), then patched to run on NixOS.
{
  lib,
  stdenv,
  rustPlatform,
  pkg-config,
  autoPatchelfHook,
  makeWrapper,
  dbus,
  libGL,
  vulkan-loader,
  libx11,
  libxcursor,
  libxinerama,
  libxext,
  libxrandr,
  libxrender,
  libxi,
  libxfixes,
  libxkbcommon,
  wayland,
  alsa-lib,
  libpulseaudio,
  fontconfig,
  udev,
  runCommand,
  mkGodot, # godot-overlay's packages.<system>."4_7_2_stable".mkGodot
}: let
  src = lib.cleanSource ../../.;
  version = lib.head (builtins.match ''.*config/version="([^"]+)".*'' (builtins.readFile ../../project.godot));

  roulibrr-ble = rustPlatform.buildRustPackage {
    pname = "roulibrr-ble";
    inherit version;
    src = ../../native/ble;
    cargoLock.lockFile = ../../native/ble/Cargo.lock;
    nativeBuildInputs = [pkg-config];
    buildInputs = [dbus];
    doCheck = false; # the tests need a Bluetooth adapter
  };

  roulibrr-router = rustPlatform.buildRustPackage {
    pname = "roulibrr-router";
    inherit version;
    src = ../../native;  # the crate includes native/ridepack/src/graph.rs
    sourceRoot = "native/router";
    cargoLock.lockFile = ../../native/router/Cargo.lock;
  };

  exported = mkGodot {
    pname = "roulibrr";
    inherit version src;
    preset = "Linux";
    # mkGodot copies addons/* from this; give it one empty folder, as cp fails on an empty glob.
    addons = [(runCommand "no-addons" {} "mkdir -p $out/nix-no-addons")];
    preBuildPhase = ''
      install -m644 ${roulibrr-ble}/lib/libroulibrr_ble.so bin/libroulibrr_ble.so
      install -m644 ${roulibrr-router}/lib/libroulibrr_router.so bin/libroulibrr_router.so
      # mkGodot installs a separate roulibrr.pck.
      sed -i 's|^binary_format/embed_pck=true|binary_format/embed_pck=false|' export_presets.cfg
    '';
    preInstallPhase = ''
      install -D -m 644 -t $out/share/roulibrr ./build/libroulibrr_ble.so ./build/libroulibrr_router.so
    '';
  };
in
  stdenv.mkDerivation {
    pname = "roulibrr";
    inherit version;
    src = exported;

    nativeBuildInputs = [autoPatchelfHook makeWrapper];
    buildInputs = [dbus stdenv.cc.cc.lib];
    # Godot dlopens these at runtime, so autoPatchelf adds them to the rpath.
    runtimeDependencies = map lib.getLib [
      libGL
      vulkan-loader
      libx11
      libxcursor
      libxinerama
      libxext
      libxrandr
      libxrender
      libxi
      libxfixes
      libxkbcommon
      wayland
      alsa-lib
      libpulseaudio
      fontconfig
      dbus
      udev
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin
      cp -r share $out/share
      # Release templates refuse --main-pack; they load the roulibrr.pck beside the binary.
      makeWrapper $out/share/roulibrr/roulibrr.x86_64 $out/bin/roulibrr
      install -Dm644 ${../app.roulibrr.trainer.desktop} $out/share/applications/app.roulibrr.trainer.desktop
      install -Dm644 ${../app.roulibrr.trainer.metainfo.xml} $out/share/metainfo/app.roulibrr.trainer.metainfo.xml
      install -Dm644 ${../roulibrr.png} $out/share/icons/hicolor/512x512/apps/app.roulibrr.trainer.png
      runHook postInstall
    '';

    meta = {
      description = "Indoor cycling with smart trainers, fully offline";
      homepage = "https://github.com/florianvazelle/Roulibrr";
      license = lib.licenses.gpl3Only;
      mainProgram = "roulibrr";
      platforms = ["x86_64-linux"];
    };
  }
