#!/usr/bin/env bash
# Builds the Android SDK (accepting its license) and the CycklingBle plugin AAR into addons/cyckling_ble_android/bin.
# NixOS can't run Gradle's downloaded aapt2, so the SDK's patched aapt2 is passed in.
set -euo pipefail
cd "$(dirname "$0")/.."
NIXPKGS_ACCEPT_ANDROID_SDK_LICENSE=1 nix-build tools/android-sdk.nix -o build/android-sdk
sdk="$(readlink -f build/android-sdk)/libexec/android-sdk"
echo "sdk.dir=$sdk" > native/android-ble/local.properties
cd native/android-ble
nix-shell -p jdk17 --run "./gradlew --no-daemon -Pandroid.aapt2FromMavenOverride=$sdk/build-tools/36.1.0/aapt2 assembleRelease"
