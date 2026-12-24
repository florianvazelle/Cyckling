#!/usr/bin/env bash
# Packs a Linux export (roulibrr.x86_64 + libroulibrr_ble.so + libroulibrr_router.so) into Roulibrr-<version>-x86_64.AppImage.
# Usage: packaging/appimage/build.sh <linux export dir> <out dir>
# Nothing from the system is bundled: Godot opens GL, X11/Wayland, audio and dbus from the host.
set -euo pipefail
src=$(realpath "$1"); out=$(realpath -m "$2")
here=$(dirname "$(realpath "$0")"); root=$here/../..
tool_version=1.9.1
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$root/project.godot")
[ -x "$src/roulibrr.x86_64" ] && [ -f "$src/libroulibrr_ble.so" ] || { echo "no Linux export in $src"; exit 1; }

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
app=$work/AppDir
install -Dm755 "$src/roulibrr.x86_64" "$app/usr/bin/roulibrr.x86_64"
install -Dm644 "$src/libroulibrr_ble.so" "$app/usr/bin/libroulibrr_ble.so"  # Godot loads GDExtensions from beside the binary
[ -f "$src/libroulibrr_router.so" ] && install -Dm644 "$src/libroulibrr_router.so" "$app/usr/bin/libroulibrr_router.so"
ln -s usr/bin/roulibrr.x86_64 "$app/AppRun"
sed -e 's/^Exec=.*/Exec=roulibrr/' -e 's/^Icon=.*/Icon=roulibrr/' "$here/../app.roulibrr.trainer.desktop" > "$app/app.roulibrr.trainer.desktop"
install -Dm644 "$app/app.roulibrr.trainer.desktop" "$app/usr/share/applications/app.roulibrr.trainer.desktop"  # appstreamcli looks for it here
cp "$here/../roulibrr.png" "$app/roulibrr.png"
install -Dm644 "$here/../app.roulibrr.trainer.metainfo.xml" "$app/usr/share/metainfo/app.roulibrr.trainer.appdata.xml"

tool=$work/appimagetool
curl -fsSL -o "$tool" "https://github.com/AppImage/appimagetool/releases/download/$tool_version/appimagetool-x86_64.AppImage"
chmod +x "$tool"
mkdir -p "$out"
# APPIMAGE_RUNNER: e.g. appimage-run on NixOS, where the tool can't run as is. Without FUSE, extract and run.
if [ -n "${APPIMAGE_RUNNER:-}" ]; then run=("$APPIMAGE_RUNNER" "$tool"); else run=("$tool" --appimage-extract-and-run); fi
ARCH=x86_64 "${run[@]}" "$app" "$out/Roulibrr-$version-x86_64.AppImage"
echo "$out/Roulibrr-$version-x86_64.AppImage"
