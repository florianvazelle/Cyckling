# Roulibrr tasks. `just` lists them.

default:
    @just --list

# Open the project in the Godot editor
edit:
    godot -e

# Run the game
run:
    godot

# Reimport assets (needed once before tests or exports on a fresh checkout)
import:
    godot --headless --import

# Unit tests, then the HUD fit check, the menu behaviour check and the staged world load
test: import
    godot --headless -s tests/run_tests.gd
    godot --headless -s tests/hud_fit_check.gd
    godot --headless -s tests/ui_check.gd
    godot --headless -s tests/notify_check.gd
    godot --headless -s tests/world_load_check.gd

# ERG check on the real trainer (ride it: see tests/trainer_check.gd)
trainer-check:
    godot --headless -s tests/trainer_check.gd

# Desktop Bluetooth library, copied into bin/
ble:
    cd native/ble && cargo build --release
    cp native/ble/target/release/libroulibrr_ble.so bin/

# Map pack builder: just ridepack build --departement 74 (downloads OSM and Copernicus data, cached in ~/.cache/ridepack)
[positional-arguments]
ridepack *args:
    cargo run --release --manifest-path native/ridepack/Cargo.toml -- "$@"

# Android Bluetooth plugin (builds the SDK through Nix)
android-plugin:
    tools/build_android_plugin.sh

# Export one preset: Web, Linux, Windows, macOS or Android
export preset="Linux": import
    #!/usr/bin/env bash
    set -euo pipefail
    path=$(awk -v p='name="{{preset}}"' '$0==p{f=1} f&&/^export_path=/{gsub(/export_path=|"/,""); print; exit}' export_presets.cfg)
    [ -n "$path" ] || { echo "unknown preset: {{preset}}"; exit 1; }
    mkdir -p "$(dirname "$path")"
    # Android is release-signed only with the key from tools/make_release_keystore.sh in the environment.
    mode=release; [ "{{preset}}" = Android ] && [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ] && mode=debug
    godot --headless --export-$mode "{{preset}}" "$path"

# Export every preset
export-all: (export "Web") (export "Linux") (export "Windows") (export "macOS") (export "Android")

# AppImage from the Linux export (run `just export Linux` first); on NixOS the tool runs through appimage-run
appimage:
    {{ if path_exists("/etc/NIXOS") == "true" { "nix-shell -p appimage-run --run 'APPIMAGE_RUNNER=appimage-run packaging/appimage/build.sh build/linux build'" } else { "packaging/appimage/build.sh build/linux build" } }}

# Snap from the Linux export (run `just export Linux` first); needs snapcraft with LXD or Multipass
snap:
    packaging/snap/stage.sh build/linux
    cd packaging && snapcraft pack

# Nix package from source (result/bin/roulibrr); `nix run .` builds and starts it
nix-build:
    nix build .#default -L

# Paint the world textures: scenery atlas, terrain layers, asphalt and noise (wipes the atlas's impostor cells)
textures:
    blender --background --factory-startup --python tools/make_textures.py -- assets/textures

# Regenerate the world models with Blender (after the textures: they render their impostors into the atlas)
models: textures
    blender --background --factory-startup --python tools/make_models.py -- assets/models

# Rig and animate the rider (after `just models`), then fail if the body tears or pinches in a clip
rider:
    blender --background --factory-startup --python tools/rig_rider.py -- assets/source/rider_body.glb assets/source/rider_rigged.glb
    blender --background --factory-startup --python tools/make_rider_anims.py -- assets/source/rider_rigged.glb assets/models/bike_generic.glb assets/models/rider.glb
    blender --background --factory-startup --python tools/check_rider_deform.py -- assets/models/rider.glb

# Render music and cues (needs nota open)
audio:
    python3 tools/make_audio.py assets/audio

# Benchmark ride at one preset (low, medium or high): prints BENCH {json}, fails over budget
bench preset="low": import
    godot -- --bench={{preset}}
