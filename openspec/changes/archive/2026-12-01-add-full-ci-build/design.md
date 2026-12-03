# Design

## Context

- `.github/workflows/native.yml` builds the NativeBle GDExtension for the three desktops and uploads one artifact per library, named after the file (`libcyckling_ble.so`, `cyckling_ble.dll`, `libcyckling_ble.dylib`).
- The Android plugin (`native/android-ble`) is built locally by `tools/build_android_plugin.sh` (Nix); Gradle copies the AAR into `addons/cyckling_ble_android/bin`, where the export plugin picks it up.
- `/android/` is git-ignored, so the Gradle build template is not in the repository.
- Tests run with `godot --headless -s tests/run_tests.gd`, which exits non-zero on any failure or script error.
- The project is on Godot 4.7.2 (`config/features` says 4.7; `build.gradle` pins `godot:4.7.2.stable`).

## Goals / Non-Goals

**Goals:** one workflow that builds and checks everything, reusing `native.yml` as is.

**Non-Goals:** signing, notarization, release-signed APK/AAB, publishing GitHub releases, caching (Cargo/Gradle/Godot downloads), Linux arm64 or Web threads builds.

## Decisions

- **`build.yml` calls `native.yml` (`workflow_call`)** instead of copying its steps. `native.yml` keeps `workflow_dispatch` but drops its `push` trigger, since `build.yml` already runs it on every push (otherwise native pushes would build twice).
- **Jobs:** `native` (reusable, 3 OS matrix) and `android-plugin` run in parallel; `export` needs both. Tests run as a step of `export` before any export, so the Godot download and import happen once. A separate test job would download Godot twice for no gain.
- **Godot from the official GitHub release** (`Godot_v4.7.2-stable_linux.x86_64.zip` and `_export_templates.tpz`), rather than a third-party action or container: no extra dependency, and the version is one env var (`GODOT_VERSION`) next to the comment that ties it to `build.gradle`.
- **Android:** JDK 17 (`actions/setup-java`), the runner's preinstalled SDK (`ANDROID_HOME`) plus `sdkmanager` for platform 36 / build-tools 36.1.0. Godot reads the SDK and JDK paths from `ANDROID_HOME`/`JAVA_HOME` as editor-setting defaults, and the debug keystore from `GODOT_ANDROID_KEYSTORE_DEBUG_*`, so no editor settings file is written. The template is installed with `--install-android-build-template`. Android is exported with `--export-debug` (debug keystore generated with `keytool` in the run); the other presets with `--export-release`.
- **macOS/Windows:** the presets already have codesign off and `modify_resources=false`, so they export from Linux without rcedit or signing tools.
- **Artifacts:** one `cyckling-builds` artifact holding `build/` (one folder per preset, as in `export_presets.cfg`). Per-platform artifacts can come later if downloads get too big.
- **Triggers:** every push, every pull request, and by hand.

## Risks / Trade-offs

- [Pushes from a branch with an open PR build twice] → accepted; it keeps the trigger simple.
- [Export templates are ~1 GB per run] → accepted for now; cache later if runs are slow.
- [`build-tools;36.1.0` or the Godot release asset names change] → the step fails loudly; update the version in one place.
- [Not run on GitHub yet] → YAML parsed locally and the test command checked locally; first real run may need small fixes.
