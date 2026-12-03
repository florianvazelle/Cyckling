# Spec Delta

## MODIFIED Requirements

### Requirement: Chart strip
The bottom of the HUD SHALL show a chart: during a workout, every block in its power-zone colour with an FTP reference line, the current position and live power drawn over it; otherwise, the last 10 minutes of power in zone colours. When heart rate is present, both charts SHALL also draw it as a line on its own bpm scale, with the scale's range labelled (50 % to 100 % of the profile's max heart rate, or 60–200 bpm when it is unset).

#### Scenario: Workout chart
- **WHEN** a workout is in progress
- **THEN** the chart shows all blocks coloured by zone, the FTP line labelled with the rider's FTP, and the rider's power so far

#### Scenario: Heart rate on the power strip
- **WHEN** a free ride is in progress with a heart rate strap and a max heart rate of 190 bpm
- **THEN** the last 10 minutes strip shows the heart rate line and the label "HR 95–190 bpm"

#### Scenario: No heart rate
- **WHEN** no heart rate source is connected
- **THEN** neither chart draws a heart rate line or range label

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context (the current and next workout block with targets in watts, or the route progress with grade and altitude) and hide it when there is no context. It SHALL show a lap card with the current lap number, its time and the best lap time, and on a route also the distance left and a small top-down map of the whole route with the rider's dot.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set with a 5-minute easy block next
- **THEN** the banner reads like "Sweet spot 1 of 2 · Next: 5:00 easy at 138 W"

#### Scenario: No context
- **WHEN** an indoor free ride without a route or workout has started
- **THEN** no banner is shown

#### Scenario: Minimap
- **WHEN** the rider is 12 km into a 40 km route
- **THEN** the lap card shows 28 km left and the minimap shows the route's shape with the rider's dot at that point

#### Scenario: Compact window
- **WHEN** the window is compact
- **THEN** the lap card and the minimap stay visible

## ADDED Requirements

### Requirement: On feel shown on the HUD
During a workout block ridden on feel, the metrics card SHALL show a clear "On feel" badge in place of a watt target, so the rider knows the trainer has let go and to ride by effort. The badge SHALL go away when the block ends.

#### Scenario: Short sprint
- **WHEN** a 30 s block at 150 % FTP starts
- **THEN** the metrics card shows "On feel" and no target watts until the next block starts
