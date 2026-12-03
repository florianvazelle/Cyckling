# Spec Delta

## MODIFIED Requirements

### Requirement: Buildings
Buildings SHALL have recognisable architecture with textured walls and roofs, windows with shutters, doors, chimneys and varied materials (stone, plaster, timber, tile). There SHALL be at least five building kinds, including farmhouses and a village church. Buildings SHALL be closed from every side the rider can see (no see-through faces or slits), their chimneys, doors and balconies SHALL sit on the roof, ground and wall they belong to, they SHALL keep their modelled size, they SHALL reach below the ground so they never float over a slope, and each far version SHALL stand on the same footprint as the near model.

#### Scenario: Farmhouse
- **WHEN** the rider passes a farmhouse in the close-up view
- **THEN** its walls, roof tiles, windows and shutters are distinct and textured

#### Scenario: Gable ends are solid
- **WHEN** the rider looks at either gable end of any building, near or far
- **THEN** the gable is drawn, with no gap or line between it and the wall below

#### Scenario: Building on a slope
- **WHEN** a building stands where the ground falls away from its centre by up to 2 m
- **THEN** its walls reach the ground on every side

#### Scenario: Chunk turns near
- **WHEN** a chunk switches a building from its far model to its near one
- **THEN** the building stays where it was, within half a metre
