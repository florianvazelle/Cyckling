# real-terrain Specification

## Purpose

When real heights are available for a route's area, the ground around the road follows the real relief, fitted smoothly to the road, while the scenery on it stays procedural.

## Requirements

### Requirement: Real ground around a covered route
When an installed pack covers a route, the ground beyond the road's shoulder and ditch SHALL follow the pack's real heights, out to the far edge of the terrain:
- real heights SHALL take full effect about 30 m from the road, beyond the procedural banks and cuts near it;
- where the route leaves the pack's area, the ground SHALL go back to procedural without a step;
- a route no pack covers, and the generated road, SHALL keep the procedural ground.

#### Scenario: Valley route
- **WHEN** the rider rides a covered route along a real valley
- **THEN** the ground rises where the real valley sides rise and falls where the real ground falls

### Requirement: Ground fitted to the road
The road SHALL never float above the ground or sink into it. The shoulder and the ditch SHALL stay as they are today. Where a route's elevation and the pack's heights disagree, the real ground SHALL be shifted along the route until it meets the road, and the shift SHALL change smoothly along the route.

#### Scenario: GPX elevation off by 15 m
- **WHEN** a GPX's elevation is 15 m above the pack's heights along its whole length
- **THEN** the ground beside the road still meets the shoulder, with no step or gap

### Requirement: Detail on the real ground
Procedural detail SHALL be added on top of the 90 m grid so the ground near the road is not smooth. Other parts of the route close by SHALL still stay above the ground, as on procedural terrain.

#### Scenario: Hairpins on real terrain
- **WHEN** a covered route climbs in hairpins
- **THEN** the upper road sits on a slope and is never buried by the real ground

### Requirement: Real ground out to the far plane
When an installed pack covers a route, the ground beyond the terrain strip SHALL also follow the pack's real heights, out to the camera's far plane. The procedural distant peaks SHALL not be placed there.

#### Scenario: Lakeside route under mountains
- **WHEN** the rider rides Lac d'Annecy with the Haute-Savoie pack
- **THEN** the real mountains around the lake stand beyond the strip, and no procedural peak is placed

### Requirement: Far ground meets the strip
The far ground SHALL meet the strip without a gap and SHALL never show through the strip or the road. The strip's edge SHALL not fade into the horizon where the far ground carries on past it.

#### Scenario: Road cut on a hillside
- **WHEN** a covered road runs across a steep slope
- **THEN** the far ground stays under the strip and the road, and rises to the real ground about 90 m out

#### Scenario: Stacked hairpins
- **WHEN** the rider climbs the hairpins above Veyrier on Lac d'Annecy with the pack
- **THEN** no ground from another leg of the climb passes over the road or the rider

### Requirement: Loading
Height data for a route SHALL be read while the ride loads, so reading it never stalls the ride.

#### Scenario: Long route
- **WHEN** the rider starts a covered 100 km route
- **THEN** the ride runs with no stalls from reading height data
