# Android SDK for Godot 4.7 Android exports (compileSdk 36, build-tools 36.1.0; use with JDK 17).
# Building it means accepting the Android SDK license:
#   NIXPKGS_ACCEPT_ANDROID_SDK_LICENSE=1 nix-build tools/android-sdk.nix -o build/android-sdk
let
  pkgs = import <nixpkgs> {
    config.allowUnfree = true;
    config.android_sdk.accept_license = builtins.getEnv "NIXPKGS_ACCEPT_ANDROID_SDK_LICENSE" == "1";
  };
in
(pkgs.androidenv.composeAndroidPackages {
  platformVersions = [ "36" ];
  buildToolsVersions = [ "36.1.0" ];
  includeNDK = false;
  includeEmulator = false;
  includeSystemImages = false;
}).androidsdk
