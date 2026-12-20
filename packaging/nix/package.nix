# Cyckling built from source: the NativeBle library, then the Godot "Linux" export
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
  xorg,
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

  cyckling-ble = rustPlatform.buildRustPackage {
    pname = "cyckling-ble";
    inherit version;
    src = ../../native/ble;
    cargoLock.lockFile = ../../native/ble/Cargo.lock;
    nativeBuildInputs = [pkg-config];
    buildInputs = [dbus];
    doCheck = false; # the tests need a Bluetooth adapter
  };

  exported = mkGodot {
    pname = "cyckling";
    inherit version src;
    preset = "Linux";
    # mkGodot copies addons/* from this; give it one empty folder, as cp fails on an empty glob.
    addons = [(runCommand "no-addons" {} "mkdir -p $out/nix-no-addons")];
    preBuildPhase = ''
      install -m644 ${cyckling-ble}/lib/libcyckling_ble.so bin/libcyckling_ble.so
      # mkGodot installs a separate cyckling.pck.
      sed -i 's|^binary_format/embed_pck=true|binary_format/embed_pck=false|' export_presets.cfg
    '';
    preInstallPhase = ''
      install -D -m 644 -t $out/share/cyckling ./build/libcyckling_ble.so
    '';
  };
in
  stdenv.mkDerivation {
    pname = "cyckling";
    inherit version;
    src = exported;

    nativeBuildInputs = [autoPatchelfHook makeWrapper];
    buildInputs = [dbus stdenv.cc.cc.lib];
    # Godot dlopens these at runtime, so autoPatchelf adds them to the rpath.
    runtimeDependencies = map lib.getLib [
      libGL
      vulkan-loader
      xorg.libX11
      xorg.libXcursor
      xorg.libXinerama
      xorg.libXext
      xorg.libXrandr
      xorg.libXrender
      xorg.libXi
      xorg.libXfixes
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
      # Release templates refuse --main-pack; they load the cyckling.pck beside the binary.
      makeWrapper $out/share/cyckling/cyckling.x86_64 $out/bin/cyckling
      install -Dm644 ${../app.cyckling.trainer.desktop} $out/share/applications/app.cyckling.trainer.desktop
      install -Dm644 ${../app.cyckling.trainer.metainfo.xml} $out/share/metainfo/app.cyckling.trainer.metainfo.xml
      install -Dm644 ${../cyckling.png} $out/share/icons/hicolor/512x512/apps/app.cyckling.trainer.png
      runHook postInstall
    '';

    meta = {
      description = "Indoor cycling with smart trainers, fully offline";
      homepage = "https://github.com/florianvazelle/Cyckling";
      license = lib.licenses.gpl3Only;
      mainProgram = "cyckling";
      platforms = ["x86_64-linux"];
    };
  }
