# linux-packages Specification

## Purpose

How Roulibrr is packaged and installed on Linux as a Snap, an AppImage and a Nix flake package, so riders get a desktop entry, an icon and a working trainer connection without unpacking a zip.

## Requirements

### Requirement: Same app in every package
Every Linux package SHALL run the same build as the plain Linux export of its version, including the NativeBle Bluetooth library. It SHALL NOT change behaviour or features.

#### Scenario: Trainer found from a package
- **WHEN** a rider starts Roulibrr from any of the three packages, with Bluetooth on and a trainer awake
- **THEN** the device search lists the trainer, as it does with the plain Linux export

#### Scenario: Version shown
- **WHEN** a package built from tag `X.Y.Z` is installed
- **THEN** the package's version is `X.Y.Z`, the same as `config/version`

### Requirement: Desktop integration
Every package SHALL install or embed a desktop entry named Roulibrr with the app icon, so the app can be launched from the desktop's app menu. Each package SHALL also carry AppStream metainfo (summary, description, licence, homepage) wherever the package format supports it.

#### Scenario: Launched from the menu
- **WHEN** a rider installs the Snap or the Nix package (or integrates the AppImage) and opens the app menu
- **THEN** Roulibrr is listed with its icon and starts when chosen

### Requirement: Snap package
Roulibrr SHALL be available as a strictly confined snap named `roulibrr`. The snap SHALL declare access to Bluetooth, the GPU, Wayland and X11, audio playback, and the user's home folder.

#### Scenario: Install from a file
- **WHEN** a rider runs `snap install --dangerous roulibrr_<version>_amd64.snap`
- **THEN** Roulibrr installs and starts, with its own saved data kept in the snap's user data folder

#### Scenario: Bluetooth not yet connected
- **WHEN** the snap's Bluetooth access is not connected (the store has not granted auto-connect)
- **THEN** the README tells the rider to run `snap connect roulibrr:bluez`, and once it is connected the device search works

#### Scenario: FIT export to Downloads
- **WHEN** a rider exports a ride from the snap
- **THEN** the file can be saved to the Downloads folder in their home

### Requirement: AppImage package
Roulibrr SHALL be available as a single `Roulibrr-<version>-x86_64.AppImage` file. The file SHALL run with no installation on x86_64 distributions that are no older than the one the Godot export templates support.

#### Scenario: Run the file
- **WHEN** a rider marks the AppImage as executable and runs it
- **THEN** Roulibrr starts, and keeps its saved data in the same `user://` folder as the plain Linux export

### Requirement: Nix package
The repository flake SHALL provide a default package and app for x86_64-linux that builds Roulibrr from source and runs on NixOS. The existing development shell SHALL stay available and unchanged.

#### Scenario: nix run
- **WHEN** a rider on NixOS runs `nix run github:florianvazelle/Roulibrr`
- **THEN** Roulibrr builds, starts with working graphics and audio, and can reach BlueZ over D-Bus

#### Scenario: Dev shell kept
- **WHEN** a developer runs `nix develop`
- **THEN** they get the same Android export shell as before
