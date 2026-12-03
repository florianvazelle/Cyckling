# Spec Delta

## Purpose

Defines what the rider sees during a ride and where, so the key numbers are found at a glance from the saddle in every kind of ride.

## ADDED Requirements

### Requirement: Metrics card
During a ride, a metrics card at the top centre SHALL show power as the largest number, then speed, cadence and heart rate (when present), with power as % FTP, W/kg, elapsed moving time and distance as smaller lines. Absent values SHALL show as "–".

#### Scenario: Focal number
- **WHEN** a ride is in progress at 250 W
- **THEN** the power value is the largest text on the HUD and its line shows the % of FTP and W/kg

#### Scenario: No heart rate strap
- **WHEN** no heart rate source is connected
- **THEN** the heart rate tile shows "–"

### Requirement: Control and mode card
The HUD SHALL show the ride controls (pause or resume, lap, finish) and, for a controllable trainer outside workouts and routes, a mode card with the ERG/level switch and − and + buttons that states what the trainer holds (for example "ERG holds 150 W").

#### Scenario: Changing ERG target
- **WHEN** the rider taps + on the mode card in ERG
- **THEN** the target rises by 10 W and the card shows the new value

### Requirement: Chart strip
The bottom of the HUD SHALL show a chart: during a workout, every block in its power-zone colour with an FTP reference line, the current position and live power drawn over it; otherwise, the last 10 minutes of power in zone colours.

#### Scenario: Workout chart
- **WHEN** a workout is in progress
- **THEN** the chart shows all blocks coloured by zone, the FTP line labelled with the rider's FTP, and the rider's power so far

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context (the current and next workout block with targets in watts, or the route progress with grade and altitude) and a lap card with the current lap number, its time and the best lap time.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set with a 5-minute easy block next
- **THEN** the banner reads like "Sweet spot 1 of 2 · Next: 5:00 easy at 138 W"

### Requirement: Readable over the 3D world
In free rides, HUD panels SHALL sit on translucent dark backgrounds so their text stays readable over any sky, snow or ground.

#### Scenario: Bright sky
- **WHEN** the free ride camera faces a bright sky
- **THEN** the HUD numbers remain readable on their panel backgrounds
