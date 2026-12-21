# Spec Delta

## MODIFIED Requirements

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
