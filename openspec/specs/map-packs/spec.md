# map-packs Specification

## Purpose

Real geographic data for offline rides, packed per country or area: the format of a map pack and how the game imports, checks, lists, deletes and credits packs, with no network access.

## Requirements

### Requirement: Pack format
A map pack SHALL be a single ZIP file with the extension `.ridepack`. It SHALL contain:
- a manifest giving the format version, the pack name, the area it covers, and the credits text;
- real heights on a grid of about 90 m, in tiles of one degree by one degree;
- the road network: geometry, road class, one-way, bridge, tunnel and surface;
- the start towns, with name and position.
A pack built by hand with the builder and a pack distributed as a DLC SHALL be the same kind of file.

#### Scenario: Pack contents
- **WHEN** a pack written by the builder is opened as a ZIP
- **THEN** it holds the manifest, one heights entry per tile it covers, the roads and the towns, and nothing else

### Requirement: Pack import
The user SHALL be able to import a `.ridepack` file from the routes screen. The pack SHALL be copied into the app's own storage and listed with its name. It SHALL be usable at once, with no restart. On web, pack import SHALL not be offered.

#### Scenario: Importing a pack
- **WHEN** the user imports a valid pack for Haute-Savoie
- **THEN** the routes screen lists the pack, and a route inside Haute-Savoie is shown as ridden on real terrain

### Requirement: Pack checks
Before a pack is kept or used, the system SHALL check it:
- it opens as a ZIP;
- its manifest is present and readable, and its format version is supported;
- every entry it reads has an expected name, with no folder climbing and no absolute path;
- every heights tile has the expected size.
A pack that fails a check SHALL be refused with a message naming the file, and SHALL not be kept. Entries the game does not expect SHALL be ignored and never written to storage.

#### Scenario: Damaged pack
- **WHEN** the user imports a file that is not a ZIP, or whose manifest is missing
- **THEN** a message says the file is not a usable map pack, and nothing is added to the list

#### Scenario: Newer format
- **WHEN** the user imports a pack whose format version is newer than the game supports
- **THEN** a message says the pack needs a newer version of the game, and it is not kept

### Requirement: Pack deletion
The user SHALL be able to delete an imported pack after confirmation. Routes it covered SHALL go back to procedural terrain, and a GPX that took its elevation from it SHALL go back to flat, the next time it loads.

#### Scenario: Deleting a pack
- **WHEN** the user deletes the only pack covering a route and confirms
- **THEN** the pack leaves the list, and the route is no longer marked as on real terrain

### Requirement: Pack credits
While at least one pack is installed, the routes screen and the credits screen SHALL show each pack's credits from its manifest, which include "© OpenStreetMap contributors" and the Copernicus credit.

#### Scenario: Credits shown
- **WHEN** a pack is installed and the user opens the routes screen or the credits screen
- **THEN** the OpenStreetMap and Copernicus credits of that pack are shown

### Requirement: No network
The game SHALL never connect to a network to get or use map data. Everything it needs SHALL come from installed packs, bundled routes and imported GPX files.

#### Scenario: Offline ride on real terrain
- **WHEN** the device has no network and a pack covering a GPX is installed
- **THEN** the GPX rides on real terrain
