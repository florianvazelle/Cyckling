# Spec Delta

## ADDED Requirements

### Requirement: Drawn routes
Routes drawn in the route editor SHALL be kept on the device and listed with the bundled and imported routes, marked as drawn, with their distance and climbing. They SHALL be deletable after confirmation and editable again with their points. Their elevation SHALL come from the installed pack each time they load. With no covering pack, they SHALL ride flat with the "no elevation data" warning.

#### Scenario: Drawn route kept
- **WHEN** the rider saves a drawn route and restarts the app
- **THEN** the route is listed as drawn with its name, distance and climbing, and can be edited

#### Scenario: Pack deleted
- **WHEN** the pack under a drawn route is deleted
- **THEN** the route is still listed and rides flat with the "no elevation data" warning, and it can't be edited until a pack with roads is installed again
