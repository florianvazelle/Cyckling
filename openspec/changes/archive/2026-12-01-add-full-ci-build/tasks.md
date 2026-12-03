# Tasks

## 1. Reuse the native build

- [x] 1.1 Add `workflow_call` to `.github/workflows/native.yml`, drop its `push` trigger and update its header comment; verify the YAML parses

## 2. Build workflow

- [x] 2.1 Add `.github/workflows/build.yml` with the `native` job calling `native.yml`; verify the YAML parses
- [x] 2.2 Add the `android-plugin` job (JDK 17, SDK platform 36 / build-tools 36.1.0, `./gradlew assembleRelease`, upload the AAR); verify the paths match `native/android-ble/build.gradle`
- [x] 2.3 Add the `export` job: download the native libraries into `bin/` and the AAR into `addons/cyckling_ble_android/bin`, install Godot 4.7.2 and its templates, import, run `tests/run_tests.gd`, then export every preset (debug keystore for Android) and upload `build/`; verify the preset names and paths match `export_presets.cfg`
- [x] 2.4 Check the test command headless with the local Godot 4.7.2 (`godot --headless --import` then `godot --headless -s tests/run_tests.gd`) and verify it runs and its exit code reflects the result (it exits 1 today on `test_language.gd`, from the unfinished `add-french-translation` change, so CI goes red until that lands)

## Workflow follow-up

- Archive the change and check `openspec/specs/ci-build/spec.md` exists.
