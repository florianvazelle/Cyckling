# Spec Delta

## Purpose

Lets the rider ride a route in a stylized 3D world, where speed follows real cycling physics and the trainer feels the road gradient through simulation mode.

## ADDED Requirements

### Requirement: Speed from physics
During a free ride, speed SHALL come from the rider's power, total mass (rider plus bike from the profile), the road grade, rolling resistance and air drag, with acceleration (no instant speed changes). This SHALL also apply to power-only sources.

#### Scenario: Climbing is slower
- **WHEN** the rider holds 200 W on a 0 % section and then on an 8 % section
- **THEN** the settled speed on the 8 % section is less than half of the flat speed

#### Scenario: Gradual acceleration
- **WHEN** the rider goes from 0 to 300 W on the flat
- **THEN** speed increases over several seconds rather than jumping to its final value

### Requirement: Road grade to the trainer
During a free ride, the system SHALL put a controllable trainer in simulation mode and keep sending the grade at the rider's position, scaled by the grade difficulty.

#### Scenario: On a climb
- **WHEN** the rider is on a 9 % section with the default 50 % difficulty
- **THEN** the trainer receives a grade of 4.5 %

### Requirement: Position and recording
The system SHALL move the rider along the route by the distance travelled, and SHALL record latitude, longitude and altitude for each sample, so exported activities show the route on a map. When the rider reaches the end of the route, the ride SHALL finish and show the summary.

#### Scenario: Map in the export
- **WHEN** a free ride is saved and exported as FIT
- **THEN** the records contain positions along the route

#### Scenario: End of the route
- **WHEN** the rider reaches the last point of the route
- **THEN** the user is told the route is complete and the ride summary is shown

### Requirement: Stylized world and route display
The system SHALL render the road around the rider with the ground following the road height and scattered low-poly scenery, and SHALL show distance done and left, current grade, altitude and an elevation profile with the rider's position.

#### Scenario: HUD on a climb
- **WHEN** the rider is 3.2 km into a 15.2 km route on a 7.5 % section
- **THEN** the display shows 3.2 km done, 12.0 km left, 7.5 % and the rider's mark on the elevation profile
