# Tasks

## 1. Shared desktop files

- [x] 1.1 Add `packaging/app.cyckling.trainer.desktop`, `packaging/app.cyckling.trainer.metainfo.xml` (text from `fastlane/metadata/android/en-US/`) and `packaging/cyckling.png` (copy of the 512 px fastlane icon); verify with `desktop-file-validate` and `appstreamcli validate --no-net` (both from nix-shell)

## 2. AppImage

- [x] 2.1 Write `packaging/appimage/build.sh <linux export dir> <out dir>`: builds the AppDir from design.md, reads the version from `project.godot`, downloads a pinned `appimagetool` and runs it with `--appimage-extract-and-run`; verify `just export Linux && just appimage` writes `build/Cyckling-0.1.2-x86_64.AppImage`
- [ ] 2.2 Add the `just appimage` recipe; verify the AppImage starts on the dev machine, the device search finds the trainer, and rides are saved in the same `user://` folder as the plain export
- [ ] 2.3 Add an `appimage` job to `build.yml` (needs `export`, downloads `cyckling-builds`, runs the script, uploads the AppImage artifact); verify on a pushed branch that the run has the artifact

## 3. Snap

- [ ] 3.1 Write `packaging/snap/snapcraft.yaml` and `stage.sh` (core24, `dump` of the staged export, gnome extension, plugs `bluez opengl wayland x11 audio-playback home desktop`, version from `project.godot`, desktop entry and icon rewritten for `$SNAP`); verify `snapcraft` builds `cyckling_0.1.2_amd64.snap` locally from `build/linux/`
- [ ] 3.2 Add the `just snap` recipe; verify `snap install --dangerous` then `snap connect cyckling:bluez` gives a running app that finds the trainer, and that a FIT export can be saved to `~/Downloads`
- [ ] 3.3 Add a `snap` job to `build.yml` (needs `export`, `snapcore/action-build` on `packaging`, uploads the `.snap`). Add a publish step: tags only, skipped when `SNAPCRAFT_STORE_CREDENTIALS` is empty. Verify a branch run uploads the snap and logs no publish

## 4. Nix package

- [x] 4.1 Add the `godot-overlay` input to `flake.nix` (nixpkgs follows) and run `nix flake lock`; verify `nix develop` still gives the Android shell (`echo $ANDROID_HOME`)
- [x] 4.2 Write `packaging/nix/package.nix`: `cyckling-ble` via `rustPlatform.buildRustPackage` (pkg-config, dbus) → `mkGodot` from `4_7_2_stable` with the .so copied into `bin/` and `embed_pck=false` → wrapper with `autoPatchelfHook`, runtime libraries (GL, vulkan, X11, xkbcommon, wayland, alsa, pulseaudio, dbus) and the desktop entry, metainfo and icon under `share/`. Verify `nix build .#default -L` succeeds. If `mkGodot` can't run in the sandbox, use the fallback in design.md and record which one was used there (mkGodot ran fine in the sandbox; no fallback)
- [ ] 4.3 Expose `packages.x86_64-linux.default` and `apps.x86_64-linux.default`, and add `just nix-build`; verify `nix run .` starts Cyckling with graphics and audio, and the device search finds the trainer
- [ ] 4.4 Add a `nix` job to `build.yml` (`cachix/install-nix-action`, `nix build .#default -L`); verify it passes on a pushed branch

## 5. Release and docs

- [x] 5.1 Make the `release` job need `snap` and `appimage`, download their artifacts and add `cyckling_<v>_amd64.snap` and `Cyckling-<v>-x86_64.AppImage` to `dist/`; verify by dry-running the Package step locally against downloaded artifacts (`ls dist/` shows both files)
- [ ] 5.2 Update the README Install section and the platform table: snap (with `snap connect cyckling:bluez`), AppImage (`chmod +x`), and `nix run github:florianvazelle/Cyckling`; verify every command as written on the dev machine

## Workflow follow-up

- Maintainer: register the `cyckling` snap name, add the `SNAPCRAFT_STORE_CREDENTIALS` secret, and request `bluez` auto-connect on the Snap Store forum.
- Check the first tagged release has both files, then archive the change.
