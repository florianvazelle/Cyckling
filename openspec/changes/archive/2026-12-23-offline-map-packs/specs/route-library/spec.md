## MODIFIED Requirements

### Requirement: Missing elevation
A GPX file whose points have no elevation SHALL take its elevation from an installed map pack covering it, each time the route loads. With no covering pack, it SHALL be a flat route with a "no elevation data" warning. Points missing elevation among points that have it SHALL take the elevation of the nearest point that has one.

#### Scenario: GPX without elevation
- **WHEN** the user imports a GPX file with no elevation values, and no pack covers it
- **THEN** the route is listed with 0 m climbing and a "no elevation data" warning

#### Scenario: GPX without elevation inside a pack
- **WHEN** the user imports a GPX file with no elevation values, and an installed pack covers it
- **THEN** the route is listed with the climbing of the real terrain, the import message says its elevation comes from the map pack, and there is no "no elevation data" warning

#### Scenario: Pack installed after the import
- **WHEN** a GPX without elevation was imported flat, and a pack covering it is installed later
- **THEN** the next time the route loads, it has real elevation
