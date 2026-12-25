# Proposal

## Why

On Linux, Cyckling ships only as a bare `cyckling.x86_64` in a zip. It has no desktop entry, no icon and no updates, and it doesn't run on NixOS. Linux riders expect to install an app through a package system, the way Android riders already do with Obtainium.

## What Changes

- Add a **Snap** (`cyckling`, strict confinement, core24). It plugs Bluetooth (`bluez`), OpenGL, Wayland/X11 and audio, and `home` so the FIT export can save to Downloads.
- Add an **AppImage** (`Cyckling-<version>-x86_64.AppImage`) with a desktop entry and icon embedded, so it runs on any recent glibc distro without installing.
- Add a **Nix flake package**: `nix run github:florianvazelle/Cyckling`. It builds from source: the Rust NativeBle library with `rustPlatform`, and the Godot export with [godot-overlay](https://github.com/florianvazelle/godot-overlay) pinned to Godot 4.7.2. The result is patched to run on NixOS. The current dev shell stays as it is.
- Add one shared desktop entry (`app.cyckling.trainer.desktop`) and AppStream metainfo, used by all three packages.
- CI builds the Snap and the AppImage from the Linux export of the same run, on every push, and checks the Nix package builds. On a tag, the `.snap` and `.AppImage` are attached to the GitHub release. The Snap is also published to the Snap Store, but only when a store credential secret exists.
- README Install section: how to install with each package.

Out of scope: Flatpak/Flathub, aarch64 builds (the Linux preset is x86_64 only), getting into nixpkgs, and desktop signing.

## Capabilities

### New Capabilities
- `linux-packages`: How Cyckling is packaged and installed on Linux (Snap, AppImage, Nix). Covers what each package must contain, what it must be allowed to reach (Bluetooth, GPU, audio, files) and how it is launched.

### Modified Capabilities
- `ci-build`: Exports now also produce the Linux packages, and tagged releases attach them. The "Unsigned builds / no secret" requirement allows an optional Snap Store credential: without it, publishing is skipped and nothing fails.

## Impact

- New files: `packaging/` (snap/snapcraft.yaml, nix/package.nix, AppImage build script, desktop entry, metainfo, icon PNG) and new outputs in `flake.nix` (packages, apps, an overlay input for godot-overlay).
- `.github/workflows/build.yml`: new `snap`, `appimage` and `nix` jobs; the `release` job uploads their files.
- `Justfile`: `just snap`, `just appimage`, `just nix-build` for local builds.
- `flake.lock` gains godot-overlay and its inputs.
- README Install section.
- One-time manual steps for the maintainer: register the `cyckling` snap name, and request `bluez` auto-connect from the Snap Store (until it's granted, users run `snap connect cyckling:bluez`).
