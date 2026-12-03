# ci-build Specification

## Purpose

Continuous integration that builds every part of Cyckling (native libraries, Android plugin, tests, exports of every platform) on each change, so breakage is seen before shipping.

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
The CI SHALL build the NativeBle library for Linux, Windows and macOS (universal), and the CycklingBle Android plugin, using one definition of each build.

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
