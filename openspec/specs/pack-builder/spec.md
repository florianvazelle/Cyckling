# pack-builder Specification

## Purpose

A command-line tool, separate from the game, that downloads real heights and roads for an area and writes a map pack the game can read.

## Requirements

### Requirement: Build a pack for an area
The builder SHALL take an area and write one `.ridepack` file in the pack format. The area is a French département, all of France, or any OpenStreetMap extract. The builder SHALL be the only piece of the project that downloads data, and it SHALL run without the game installed.

#### Scenario: One département
- **WHEN** the builder is run for Haute-Savoie
- **THEN** it writes a pack covering Haute-Savoie that the game imports and uses

#### Scenario: France
- **WHEN** the builder is run for France
- **THEN** it writes a pack covering metropolitan France and prints its size, with the share taken by heights, roads and towns

### Requirement: Height data
The builder SHALL take heights from Copernicus GLO-90 and store them in whole metres on the source's 90 m grid, one tile per degree. Tiles with no land SHALL be left out.

#### Scenario: Height accuracy
- **WHEN** a pack's height is read at a source grid point
- **THEN** it matches the source height there to within 1 m

### Requirement: Road data
The builder SHALL take roads from OpenStreetMap and keep only roads a bike may ride:
- motorways, motorway links and roads with private access SHALL be left out;
- tracks and paths SHALL be kept and marked, so the rider can choose whether to use them;
- each road SHALL keep its class, one-way, bridge, tunnel and surface;
- shapes SHALL be simplified to within about 5 m, and junctions SHALL always be kept;
- roads SHALL be written as a big-road graph for the whole area and one graph per 1°×1° tile, as the pack format says;
- a road crossing a tile edge SHALL be split there, so the pieces on both sides meet at the same point.

#### Scenario: Motorway left out
- **WHEN** the source area holds a motorway
- **THEN** no road of the pack follows it

#### Scenario: Road across a tile edge
- **WHEN** a road crosses the 46° N line
- **THEN** its piece in each tile ends at the same point on the line, so a leg can follow it from one tile into the next

#### Scenario: Big road in both graphs
- **WHEN** a primary road runs through a tile
- **THEN** it is in the big-road graph and in that tile's graph, along the same points

### Requirement: Credits and licences
Every pack SHALL carry in its manifest the OpenStreetMap credit ("© OpenStreetMap contributors", ODbL) and the Copernicus credit for the heights.

#### Scenario: Manifest credits
- **WHEN** a built pack's manifest is read
- **THEN** it holds both credits

### Requirement: Parallel, reproducible builds
The builder SHALL spread its work over the machine's available cores. The pack it writes SHALL NOT depend on the number of cores or on the order in which parallel work finishes: from the same inputs it SHALL hold the same entries, in the same order, with the same bytes.

#### Scenario: Same pack on many cores
- **WHEN** a pack is built from the same extract and the same height tiles on an 8-core machine, and again by the earlier single-core builder
- **THEN** both packs list the same entries in the same order, and every entry has the same bytes

#### Scenario: Cores used
- **WHEN** a France pack is built on a machine with several cores
- **THEN** reading the extract, preparing the height tiles and compressing the entries each keep more than one core busy
