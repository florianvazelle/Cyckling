#!/usr/bin/env bash
# Copies a Linux export and the app version into packaging/, the snapcraft project dir.
# Usage: packaging/snap/stage.sh <linux export dir>
set -euo pipefail
here=$(dirname "$(realpath "$0")"); pkg=$here/..
[ -f "$1/cyckling.x86_64" ] || { echo "no Linux export in $1"; exit 1; }
rm -rf "$pkg/linux"
cp -r "$1" "$pkg/linux"
sed -n 's/^config\/version="\(.*\)"/\1/p' "$pkg/../project.godot" > "$pkg/version"
