# Spec Delta

## Purpose

Turns a ride into a journey through French landscapes (fields, forest, vineyard and mountain) chosen from the route itself, so the world beside the road changes mood along the way.

## ADDED Requirements

### Requirement: Areas along the route
In the 3D world, every part of a route SHALL belong to one of four areas: fields, forest, vineyard or mountain. The areas SHALL be worked out from the route alone, so the same route SHALL always give the same areas in the same places, on every ride and after a ride is continued from a crash.

#### Scenario: Same route twice
- **WHEN** the rider rides the same route on two days
- **THEN** each area starts and ends at the same distance both times

#### Scenario: Continued ride
- **WHEN** a ride is recovered 12 km into a route
- **THEN** the area at 12 km is the same as before the crash

### Requirement: Mountain from the terrain
A stretch SHALL be mountain when it lies on a climb with at least 150 m of gain, or at least 400 m above the route's lowest point. A route without elevation, and the generated indoor road, SHALL have no mountain.

#### Scenario: Alpine climb
- **WHEN** a route has a 9 km climb with 700 m of gain
- **THEN** the area along that climb is mountain

#### Scenario: Flat route
- **WHEN** a route stays within 50 m of its lowest point and has no climb
- **THEN** none of it is mountain

### Requirement: Lowland sequence
Outside mountain, the route SHALL be split into stretches of 3 to 6 km, each fields, forest or vineyard, and no two neighbouring stretches SHALL be the same area. A leftover piece shorter than 3 km SHALL join the stretch before it.

#### Scenario: Long flat route
- **WHEN** a flat 40 km route is ridden
- **THEN** it passes through at least 7 stretches, each 3 to 6 km long (the last up to 9 km), and never repeats an area back to back

### Requirement: What each area shows
Each area SHALL have its own ground colours, terrain shape and scenery beside the road, never on the road itself:
- fields: open ground with wheat-gold and sunflower-yellow bands, hay bales, and rows of plane trees or poplars along the road
- forest: dense trees close to the road and darker ground
- vineyard: rows of vines on gentle slopes, and low stone walls
- mountain: deeper valleys, rocks and pines, chalets, and distant peaks on the horizon

#### Scenario: Vineyard
- **WHEN** the rider is in a vineyard stretch in the far view
- **THEN** rows of vines run beside the road on both sides, and no vine stands on the asphalt

#### Scenario: Mountain horizon
- **WHEN** the rider is on a mountain stretch in the morning
- **THEN** peaks are visible in the distance beyond the nearby ground

### Requirement: Gentle transitions
Where one area meets the next, the change SHALL be spread over 500 m: the scenery of both areas is mixed and the ground colours blend, with no sudden line across the landscape.

#### Scenario: Forest into fields
- **WHEN** the rider rides from a forest stretch into a fields stretch
- **THEN** the trees thin out and the ground lightens over about 500 m

### Requirement: Area name on entry
When the rider enters a new area during a ride, the HUD SHALL show its name ("Fields", "Forest", "Vineyards", "Mountains") in the contextual card row for 5 seconds. The name SHALL also be shown for the area the ride starts in, once the rider starts pedalling. It SHALL be translated with the app language.

#### Scenario: Entering the vineyards
- **WHEN** the rider rides from fields into a vineyard stretch
- **THEN** a "Vineyards" card appears for 5 seconds and then goes away

#### Scenario: French
- **WHEN** the app language is French and the rider enters a mountain stretch
- **THEN** the card says "Montagne"

### Requirement: Areas within the graphics budget
Every area SHALL scale its scenery with the graphics preset as the scenery does today, and SHALL keep each 500 m stretch within the same triangle budget on High, so frame rate does not depend on the area.

#### Scenario: Low preset in a forest
- **WHEN** a ride on Low passes through a forest stretch
- **THEN** the forest has fewer trees than on High, and the frame rate offer and dynamic resolution behave as on any other stretch
