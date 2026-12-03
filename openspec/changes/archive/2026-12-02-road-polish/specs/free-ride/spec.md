# Spec Delta

## ADDED Requirements

### Requirement: Road markings
In the 3D world the road SHALL show a continuous white line along each edge and a dashed white centre line, on routes and on the generated road alike. The lines SHALL follow the road through bends and slopes without gaps between samples, and SHALL be visible in every time of day.

#### Scenario: Straight road
- **WHEN** the rider looks ahead on a straight stretch in the far view
- **THEN** both edge lines and the dashed centre line are visible and continuous to the fog

#### Scenario: Night
- **WHEN** the rider rides at night
- **THEN** the lines near the rider are lit by the headlight and stand out from the asphalt

### Requirement: Asphalt surface
The road surface SHALL look like asphalt: a dark grey tint lighter than the night sky, with fine grain that stays steady (no shimmer or swimming) as the rider moves.

#### Scenario: Close-up view
- **WHEN** the rider switches to the close-up view while riding
- **THEN** the road shows a fine grain that moves with the road, not with the camera

### Requirement: Smooth road and ground shading
The road and the ground beside it SHALL be shaded smoothly across samples, so bends and changes of grade show no visible crease or band at sample boundaries.

#### Scenario: Long bend
- **WHEN** the rider rides a long, gentle bend on a sunny morning
- **THEN** the light on the road changes gradually through the bend, with no stripes every 10 m

### Requirement: No folded corners
On a corner tighter than the road's half-width, the road's inner edge and its edge line SHALL stop short of the corner's centre and SHALL never cross the centre line or the other edge. The route, the rider's position and the recording SHALL be unchanged.

#### Scenario: Hairpin
- **WHEN** a route has a hairpin with a turn radius under 3 m
- **THEN** the road at the hairpin is one continuous surface with no part folded over another, and the inner edge stays on its own side of the centre line

#### Scenario: Route data untouched
- **WHEN** the same GPX ride is recorded before and after this change
- **THEN** the recorded positions and distances are identical
