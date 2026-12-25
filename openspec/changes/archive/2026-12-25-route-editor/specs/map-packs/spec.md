# Spec Delta

## MODIFIED Requirements

### Requirement: Pack format
A map pack SHALL be a single ZIP file with the extension `.ridepack`. It SHALL contain:
- a manifest giving the format version, the pack name, the area it covers, and the credits text;
- real heights on a grid of about 90 m, in tiles of one degree by one degree;
- a small relief shading image per heights tile, for the map;
- the big roads (primary, trunk and secondary) of the whole area as one road graph;
- every rideable road as one road graph per tile of one degree by one degree, each readable on its own;
- for every road: geometry, road class, one-way, bridge, tunnel and surface;
- the start towns, with name, position, population and kind (city, town or village).
A pack built by hand with the builder and a pack distributed as a DLC SHALL be the same kind of file. The current format is 2.

#### Scenario: Pack contents
- **WHEN** a pack written by the builder is opened as a ZIP
- **THEN** it holds the manifest, one heights entry and one shading image per tile it covers, the big-road graph, one road entry per tile with roads, and the towns, and nothing else

#### Scenario: One tile read alone
- **WHEN** the game reads the road entry of one tile
- **THEN** it gets that tile's roads without reading any other road entry

### Requirement: Pack checks
Before a pack is kept or used, the system SHALL check it:
- it opens as a ZIP;
- its manifest is present and readable, and its format version is supported;
- every entry it reads has an expected name, with no folder climbing and no absolute path;
- every heights tile has the expected size;
- in a format 2 pack, the big-road graph and every road tile the manifest lists are present and start with their expected header.
A pack that fails a check SHALL be refused with a message naming the file, and SHALL not be kept. Entries the game does not expect SHALL be ignored and never written to storage.

#### Scenario: Damaged pack
- **WHEN** the user imports a file that is not a ZIP, or whose manifest is missing
- **THEN** a message says the file is not a usable map pack, and nothing is added to the list

#### Scenario: Newer format
- **WHEN** the user imports a pack whose format version is newer than the game supports
- **THEN** a message says the pack needs a newer version of the game, and it is not kept

#### Scenario: Missing road tile
- **WHEN** the user imports a format 2 pack whose manifest lists a road tile the ZIP does not hold
- **THEN** a message says the file is not a usable map pack, and it is not kept

## ADDED Requirements

### Requirement: Format 1 packs
The game SHALL keep importing and using format 1 packs for real heights. A format 1 pack SHALL be listed with a note that it must be rebuilt to draw routes.

#### Scenario: Old pack kept
- **GIVEN** a format 1 Haute-Savoie pack is installed
- **WHEN** the rider rides a GPX inside Haute-Savoie
- **THEN** the route rides on real terrain, and the pack list says the pack must be rebuilt to draw routes
