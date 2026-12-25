# route-library Specification

## Purpose

Provides the real-world routes riders can ride, bundled with the app or imported from GPX files, processed into distance, elevation, grade and coordinates without any network access.

## Requirements

### Requirement: Bundled routes
The system SHALL ship at least 3 routes made from OpenStreetMap data with elevation: a flat or lightly rolling loop, a rolling route and a famous climb. The app SHALL credit OpenStreetMap contributors (ODbL) for them.

#### Scenario: Library on first launch
- **WHEN** the user opens the routes screen for the first time
- **THEN** at least 3 routes are listed, each with its distance and total climbing, and the OpenStreetMap credit is shown

### Requirement: GPX import
The system SHALL import a route from a local GPX file (track or route points), keep it on the device and list it with the bundled routes. Imported routes SHALL be deletable after confirmation. A file with fewer than 2 points SHALL be refused with a message.

#### Scenario: Import keeps the route
- **WHEN** the user imports a GPX file and restarts the app
- **THEN** the route is still listed with its name, distance and climbing

#### Scenario: Not a usable GPX
- **WHEN** the user imports a file with no track or route points
- **THEN** the import is refused with a message and nothing is added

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

### Requirement: Route processing
The system SHALL resample a route every 10 m along its length, smooth the elevation, compute the grade between samples clamped to -25..+25 %, and compute total distance and total climbing from the smoothed elevation.

#### Scenario: Steady climb
- **WHEN** a route climbs 100 m in a straight line over 1 km
- **THEN** its distance is 1 km, its climbing is 100 m, and the grade along it is 10 %

### Requirement: Drawn routes
Routes drawn in the route editor SHALL be kept on the device and listed with the bundled and imported routes, marked as drawn, with their distance and climbing. They SHALL be deletable after confirmation and editable again with their points. Their elevation SHALL come from the installed pack each time they load. With no covering pack, they SHALL ride flat with the "no elevation data" warning.

#### Scenario: Drawn route kept
- **WHEN** the rider saves a drawn route and restarts the app
- **THEN** the route is listed as drawn with its name, distance and climbing, and can be edited

#### Scenario: Pack deleted
- **WHEN** the pack under a drawn route is deleted
- **THEN** the route is still listed and rides flat with the "no elevation data" warning, and it can't be edited until a pack with roads is installed again
