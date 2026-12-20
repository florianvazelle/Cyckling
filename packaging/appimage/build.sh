#!/usr/bin/env bash
# Packs a Linux export (cyckling.x86_64 + libcyckling_ble.so) into Cyckling-<version>-x86_64.AppImage.
# Usage: packaging/appimage/build.sh <linux export dir> <out dir>
# Nothing from the system is bundled: Godot opens GL, X11/Wayland, audio and dbus from the host.
set -euo pipefail
src=$(realpath "$1"); out=$(realpath -m "$2")
here=$(dirname "$(realpath "$0")"); root=$here/../..
tool_version=1.9.1
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$root/project.godot")
[ -x "$src/cyckling.x86_64" ] && [ -f "$src/libcyckling_ble.so" ] || { echo "no Linux export in $src"; exit 1; }

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
app=$work/AppDir
install -Dm755 "$src/cyckling.x86_64" "$app/usr/bin/cyckling.x86_64"
install -Dm644 "$src/libcyckling_ble.so" "$app/usr/bin/libcyckling_ble.so"  # Godot loads GDExtensions from beside the binary
ln -s usr/bin/cyckling.x86_64 "$app/AppRun"
sed -e 's/^Exec=.*/Exec=cyckling/' -e 's/^Icon=.*/Icon=cyckling/' "$here/../app.cyckling.trainer.desktop" > "$app/app.cyckling.trainer.desktop"
install -Dm644 "$app/app.cyckling.trainer.desktop" "$app/usr/share/applications/app.cyckling.trainer.desktop"  # appstreamcli looks for it here
cp "$here/../cyckling.png" "$app/cyckling.png"
install -Dm644 "$here/../app.cyckling.trainer.metainfo.xml" "$app/usr/share/metainfo/app.cyckling.trainer.appdata.xml"

tool=$work/appimagetool
curl -fsSL -o "$tool" "https://github.com/AppImage/appimagetool/releases/download/$tool_version/appimagetool-x86_64.AppImage"
chmod +x "$tool"
mkdir -p "$out"
# APPIMAGE_RUNNER: e.g. appimage-run on NixOS, where the tool can't run as is. Without FUSE, extract and run.
if [ -n "${APPIMAGE_RUNNER:-}" ]; then run=("$APPIMAGE_RUNNER" "$tool"); else run=("$tool" --appimage-extract-and-run); fi
ARCH=x86_64 "${run[@]}" "$app" "$out/Cyckling-$version-x86_64.AppImage"
echo "$out/Cyckling-$version-x86_64.AppImage"
