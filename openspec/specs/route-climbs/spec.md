# route-climbs Specification

## Purpose

Finds the climbs on a route and, while riding it, shows how much of the current climb is left, then the time and personal best at its summit.

## Requirements

### Requirement: Climbs found in the route
The system SHALL find the climbs of a route with elevation data: stretches of at least 500 m that gain at least 30 m at an average of at least 3 %, where short dips that lose less than 10 m do not end a climb. Routes without elevation data and generated roads SHALL have no climbs.

#### Scenario: Steady climb
- **WHEN** a route has 2 km flat, then 3 km at 6 %, then 2 km flat
- **THEN** it has one climb starting near 2 km, about 3 km long and gaining about 180 m

#### Scenario: Short ramp
- **WHEN** a route rises 20 m over 300 m and is otherwise flat
- **THEN** it has no climbs

#### Scenario: Flat route
- **WHEN** a route has no elevation data
- **THEN** it has no climbs and no climb card is ever shown

### Requirement: Climb card
While the rider is on a climb, the route banner SHALL show the climb in place of the route progress: the distance left to the top, the height left to gain and the time since the climb started as its text, and the climb's elevation profile coloured by steepness with the rider's position in place of the whole-route profile. The grade SHALL stay in the lap card (see ride-hud). No separate climb card SHALL be shown. At the top, the banner SHALL go back to the route progress.

#### Scenario: Halfway up
- **WHEN** the rider is 1.5 km into a 3 km climb at 6 % after 9 minutes on it
- **THEN** the route banner shows about 1.5 km and 90 m left, a climb time of 9:00, and the rider's marker halfway along a profile coloured by grade, and the lap card shows "6.0 %"

#### Scenario: One card in the middle
- **WHEN** the rider is on a climb in a 1280×720 window
- **THEN** the route banner is the only card between the metrics card and the bottom row, apart from a summit or sprint card

#### Scenario: Over the top
- **WHEN** the rider passes the top of the climb
- **THEN** the banner shows the route name and progress with the whole-route profile again

### Requirement: Summit card and personal best
When the rider reaches the top of a climb, the HUD SHALL show a summit card for about 10 seconds with the climb time and the rider's best time for that climb on that route. A faster time SHALL become the new best, be marked as one, and be kept on the device across launches.

#### Scenario: First time up
- **WHEN** the rider tops a climb never ridden before in 18:20
- **THEN** the summit card shows 18:20 marked as a new best, and the next ride of that route shows 18:20 as the best

#### Scenario: Slower than best
- **WHEN** the best for a climb is 17:05 and the rider tops it in 18:20
- **THEN** the summit card shows 18:20 and "best 17:05", and the best stays 17:05

#### Scenario: Paused on the climb
- **WHEN** the rider pauses for 2 minutes during a climb
- **THEN** the paused time is not counted in the climb time
