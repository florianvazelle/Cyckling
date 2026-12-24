# Spec Delta

## MODIFIED Requirements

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
