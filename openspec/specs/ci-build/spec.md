# ci-build Specification

## Purpose

Continuous integration that builds every part of Roulibrr (native libraries, Android plugin, tests, exports of every platform) on each change, so breakage is seen before shipping.

## Requirements

### Requirement: Build on every change
The CI SHALL run the full build on every push and pull request, and SHALL be startable by hand.

#### Scenario: Push triggers a build
- **WHEN** a commit is pushed to any branch
- **THEN** the full build runs for that commit

#### Scenario: Manual run
- **WHEN** a maintainer starts the build workflow by hand
- **THEN** the full build runs on the chosen branch

### Requirement: Native libraries for every desktop
The CI SHALL build the NativeBle library for Linux, Windows and macOS (universal), and the RoulibrrBle Android plugin, using one definition of each build.

#### Scenario: Native artifacts produced
- **WHEN** the build runs
- **THEN** a Linux, a Windows and a macOS NativeBle library and the Android plugin AAR are produced

### Requirement: Tests gate the exports
The CI SHALL run the headless test suite with the pinned Godot version, and SHALL NOT export any preset when a test fails.

#### Scenario: Failing test
- **WHEN** a test fails or a test script does not compile
- **THEN** the build fails and no export is produced

### Requirement: Export every preset
The CI SHALL export every preset in `export_presets.cfg` with the pinned Godot version, packaging the native libraries and Android plugin built in the same run, and SHALL upload the exported builds.

#### Scenario: All presets exported
- **WHEN** the tests pass
- **THEN** the Web, Linux, Windows, macOS and Android exports are built and downloadable from the run

#### Scenario: Export fails
- **WHEN** any preset fails to export
- **THEN** the build fails

### Requirement: Unsigned builds
The CI SHALL NOT need any secret. Desktop builds are unsigned and the Android build is signed with a debug key generated in the run.

#### Scenario: Fork pull request
- **WHEN** the build runs for a pull request from a fork without access to secrets
- **THEN** every job still runs and produces its builds

### Requirement: Linux packages on every change
The CI SHALL build the Snap and the AppImage from the Linux export of the same run, and SHALL build the Nix package, on every push and pull request. Their files SHALL be downloadable from the run.

#### Scenario: Packages built
- **WHEN** the Linux export succeeds
- **THEN** a `.snap` and an `.AppImage` are built from it and uploaded with the run, and the Nix package builds

#### Scenario: Package build fails
- **WHEN** the Snap, AppImage or Nix build fails
- **THEN** the build fails

### Requirement: Linux packages in releases
On a version tag, the GitHub release SHALL include the `.snap` and the `.AppImage` built in that run, alongside the existing zips and APK.

#### Scenario: Tag released
- **WHEN** tag `X.Y.Z` is pushed and the build passes
- **THEN** the release `X.Y.Z` lists `roulibrr_X.Y.Z_amd64.snap` and `Roulibrr-X.Y.Z-x86_64.AppImage`

### Requirement: Releases do not wait for macOS
On a version tag, the CI SHALL create the GitHub release without waiting for the macOS jobs, and SHALL add the macOS zip to the existing release once those jobs succeed, including when they are re-run later.

#### Scenario: No macOS runner
- **WHEN** tag `X.Y.Z` is pushed and no macOS runner is available
- **THEN** the release `X.Y.Z` is created with every other file

#### Scenario: macOS jobs re-run
- **WHEN** the failed or cancelled macOS jobs of that run are re-run and succeed
- **THEN** `roulibrr-X.Y.Z-macos.zip` is added to the release `X.Y.Z` and the website is rebuilt

### Requirement: Optional Snap Store publishing
On a version tag, the CI SHALL publish the snap to the Snap Store stable channel only when a store credential secret is set. Without the secret it SHALL skip publishing without failing, and SHALL never publish from a branch or pull request.

#### Scenario: Tag with credential
- **WHEN** tag `X.Y.Z` builds and the store credential secret exists
- **THEN** the snap `X.Y.Z` is released to the stable channel

#### Scenario: No credential
- **WHEN** a tag builds in a repository without the store credential secret
- **THEN** publishing is skipped, and the release still has the `.snap` file

#### Scenario: Pull request
- **WHEN** the build runs for a branch or a pull request
- **THEN** nothing is published to the Snap Store
