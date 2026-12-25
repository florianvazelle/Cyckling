# Spec Delta

## ADDED Requirements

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
- **THEN** the release `X.Y.Z` lists `cyckling_X.Y.Z_amd64.snap` and `Cyckling-X.Y.Z-x86_64.AppImage`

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
