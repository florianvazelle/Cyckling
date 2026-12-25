# Design

## Context

- The Linux preset exports `build/linux/cyckling.x86_64` with the pck embedded (`binary_format/embed_pck=true`). It also exports `libcyckling_ble.so` next to it: the Rust GDExtension (btleplug), which talks to BlueZ over D-Bus and so loads `libdbus-1.so.3`.
- The renderer is `gl_compatibility`. Godot opens X11/Wayland, GL and audio libraries at runtime, so the export works on any distro that has them and needs nothing bundled.
- `build.yml` already runs `export` (every preset, artifact `cyckling-builds`) and then `release` on a tag. On tags it already needs the Android keystore secret, so the `ci-build` "Unsigned builds" requirement is out of date. This change doesn't fix that; it adds only the optional Snap secret.
- `flake.nix` holds only an Android dev shell (nixpkgs-unstable, flake-utils).
- godot-overlay publishes `packages.x86_64-linux."4_7_2_stable"`, the official editor wrapped in an FHS env. That package has a `mkGodot` builder, with 4.7.2 export templates baked in, which imports and exports a project and installs it.
- Icons available: `icon.svg`, and a 512 px PNG at `fastlane/metadata/android/en-US/images/icon.png`.

## Goals / Non-Goals

**Goals:**
- One set of desktop files (desktop entry, metainfo, icon) shared by all three packages.
- Snap and AppImage wrap the exact binary the CI exported in the same run. Nothing is re-exported, and no release has to exist first.
- Local builds with `just snap`, `just appimage` and `nix build`.

**Non-Goals:**
- Bundling system libraries (GL, X11, dbus) in the AppImage.
- arm64 builds, Flatpak, nixpkgs upstreaming.

## Decisions

### Repack the CI export instead of downloading release zips
Marble's snapcraft.yaml and AppImage recipe download `…/releases/download/<version>/…zip`. That means bumping version strings by hand, and packages can only be built after a release exists. Here the `snap` and `appimage` jobs download the `cyckling-builds` artifact and package `build/linux/` directly. The version is read from `project.godot` (`config/version`), the same way the Android step does.

### Snap: core24, `dump` plugin, gnome extension
- `packaging/snap/snapcraft.yaml`, with `packaging/` as the snapcraft project dir. snapcraft can't see outside it, so `packaging/snap/stage.sh` first copies the export to `packaging/linux` and the version to `packaging/version` (both gitignored). One part with `plugin: dump` and `source: linux`, plus the desktop entry and icon. `override-pull` sets the version from `packaging/version`.
- `extensions: [gnome]` provides GL, Wayland, X11, fonts and desktop integration on core24. The alternative, listing `stage-packages` by hand, is what Marble did on core20, and it breaks easily.
- Plugs: `bluez`, `opengl`, `wayland`, `x11`, `audio-playback`, `home`, `desktop`. `home` is for the FIT export, which opens a FileDialog on `OS.SYSTEM_DIR_DOWNLOADS`. `bluez` is not auto-connected by default, so the README documents `snap connect cyckling:bluez` until the store grants auto-connect.
- Built in CI with `snapcore/action-build` (path `packaging`), after the export is staged artifact is unpacked into `build/`. Locally, `just snap` needs snapcraft with LXD or Multipass. Canonical's `ghcr.io/canonical/snapcraft` images build in destructive mode but can't use the `gnome` extension (its command-chain files are missing). Without the extension they still check the part: version, files, desktop entry.
- `packaging/` (with `snap/` and `nix/` inside) holds a `.gdignore`, so Godot neither imports nor exports their files.
- Publishing uses `snapcore/action-publish` with `SNAPCRAFT_STORE_CREDENTIALS`. The step runs only on a tag. A shell check turns "secret empty" into a skip, the same pattern as the keystore step.

### AppImage: appimagetool on a plain AppDir, not pkg2appimage
pkg2appimage pulls Ubuntu trusty debs (Marble), which is dead weight for a Godot 4 export and can shadow the host's GL drivers. Instead, `packaging/appimage/build.sh` builds an AppDir:

```
AppDir/
  AppRun -> usr/bin/cyckling.x86_64
  app.cyckling.trainer.desktop
  cyckling.png
  usr/bin/cyckling.x86_64
  usr/bin/libcyckling_ble.so
  usr/share/metainfo/app.cyckling.trainer.appdata.xml
```

Then `appimagetool` (a pinned release, run with `--appimage-extract-and-run`, so the runner needs no FUSE) produces `Cyckling-<version>-x86_64.AppImage`. Godot looks for GDExtension libraries next to the executable, so `libcyckling_ble.so` stays beside it.

### Nix: from source with godot-overlay's `mkGodot`, then a NixOS wrapper
`packaging/nix/package.nix`, called from `flake.nix`:
1. `cyckling-ble`: `rustPlatform.buildRustPackage` on `native/ble`, with `cargoLock.lockFile = native/ble/Cargo.lock`, `pkg-config`, and `buildInputs = [dbus]`.
2. `godot.mkGodot { preset = "Linux"; preBuildPhase = copy cyckling-ble's .so into bin/; }`. `mkGodot` expects a separate pck, so the pre-build also sets `binary_format/embed_pck=false` in the build tree (sed on the copied `export_presets.cfg`), and its install step finds `cyckling.pck`.
3. The release export templates refuse `--main-pack`, which `mkGodot`'s own wrapper passes, so the final wrapper runs the binary without it: Godot loads the `cyckling.pck` beside it. `mkGodot` also sets the interpreter to `/lib64/ld-linux…`, which doesn't exist on NixOS. A small wrapper derivation runs `autoPatchelfHook` with Godot's runtime libraries (the same list as godot-overlay's `mkNixosPatch`: libGL, vulkan-loader, X11 libs, libxkbcommon, alsa-lib, plus libpulseaudio, wayland and dbus). It installs the desktop entry, metainfo and icon under `share/`.

Flake: a new input `godot-overlay` (`inputs.nixpkgs.follows = "nixpkgs"`). New outputs `packages.x86_64-linux.default` and `apps.x86_64-linux.default`. `devShells.default` stays as it is. Packages are only for `x86_64-linux`, because the preset and the native library target only that.

Alternative considered: repacking the release zip with `autoPatchelfHook`. That is simpler, but it needs a release and a hash bump on every version. Keep it as the fallback if `mkGodot` can't run in the sandbox (see Risks).

### Shared desktop files in `packaging/`
- `packaging/app.cyckling.trainer.desktop`: `Name=Cyckling`, `Exec=cyckling`, `Icon=app.cyckling.trainer`, `Categories=Game;Sports;`. Each package rewrites `Exec` and `Icon` for its layout with sed, as Marble does.
- `packaging/app.cyckling.trainer.metainfo.xml`: summary and description from `fastlane/metadata/android/en-US/` and a `<releases>` entry, checked with `appstreamcli validate` in CI where it's cheap to do.
- Icon: the 512 px fastlane PNG, copied to `packaging/cyckling.png`. The app ID matches the Android `package/unique_name`.

### CI layout
`export` → (`snap`, `appimage`) in parallel. `nix` runs on its own (it builds from source). `release` gains `needs: [export, snap, appimage]` and uploads the two extra files. The `nix` job uses `cachix/install-nix-action` and runs `nix build .#default -L`.

## Risks / Trade-offs

- [godot-overlay's editor is an FHS env (bubblewrap), which may not start inside the Nix build sandbox] → Try it first. If it fails, use the overlay's raw editor binary with `autoPatchelf`, or fall back to repacking the release zip.
- [The `bluez` plug isn't auto-connected, so the device search silently finds nothing from a fresh snap] → README step, a store auto-connect request, and the device screen already reports "no trainer found".
- [The `gnome` extension adds a large content snap download on first install] → Accepted. It's shared with other GNOME snaps and saves maintaining a list of stage-packages.
- [The AppImage relies on host libdbus and GL] → Any desktop with BlueZ has libdbus, and bundling GL breaks drivers.
- [The Nix CI job is slow (Godot import and Rust build every push)] → Run it only on `main`, tags and PRs touching `flake.*`, `nix/` or `native/ble/`, if it turns out too slow.
- [The Snap Store name `cyckling` may be taken] → Register it before the first tagged release. Publishing is skipped without the secret, so nothing breaks meanwhile.

## Migration Plan

Additive. The existing Linux zip stays in releases. Rollback means removing the new jobs and files.
