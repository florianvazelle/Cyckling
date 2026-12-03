# Spec Delta

## MODIFIED Requirements

### Requirement: Readable over the 3D world
In free rides, HUD panels SHALL sit on translucent dark navy backgrounds without outline borders, so their text stays readable over any sky, snow or ground. HUD numbers SHALL use the display face, and HUD text SHALL keep at least 4.5:1 contrast against its panel.

#### Scenario: Bright sky
- **WHEN** the free ride camera faces a bright sky
- **THEN** the HUD numbers remain readable on their panel backgrounds

#### Scenario: Snow
- **WHEN** the rider rides through a snowy area at noon
- **THEN** every HUD panel stays visibly darker than the scene behind it, and no panel has an outline

## ADDED Requirements

### Requirement: Zone-coloured power
The power tile SHALL be coloured by the power zone of the current power (as % of FTP), using the same zone colours as the workout chart and the power strip. A thin zone gauge under the power number SHALL show all zones, with a marker at the current power. When the zone changes, the colour SHALL cross-fade rather than snap.

#### Scenario: Threshold effort
- **WHEN** a rider with a 200 W FTP rides at 200 W
- **THEN** the power tile uses the threshold zone colour and the gauge marker sits in the threshold zone

#### Scenario: Easing off
- **WHEN** power falls from 260 W to 120 W with a 200 W FTP
- **THEN** the tile cross-fades from the anaerobic zone colour to the easy zone colour within about 0.3 s

#### Scenario: Not pedalling
- **WHEN** no power value is present
- **THEN** the power tile shows "–" in its neutral navy colour, and the gauge shows no marker

### Requirement: Icon-labelled metric cells
Speed, cadence, heart rate, elapsed time and distance SHALL each appear in a compact cell beside the power tile, in the same bar. Each cell SHALL show an icon, the number and a small unit. Heart rate SHALL use a red accent and the other cells the text colour. The bar SHALL be one panel at the top centre of the HUD.

#### Scenario: Reading cadence
- **WHEN** the rider pedals at 92 rpm
- **THEN** the cadence cell shows its icon, "92" and "rpm", in the same bar as power

#### Scenario: Heart rate arrives
- **WHEN** the first heart rate value arrives during a ride
- **THEN** a heart rate cell fades in with the heart icon in red, instead of appearing in a single frame

### Requirement: Workout block progress bar
During a workout, the context banner SHALL sit directly under the metrics bar. It SHALL show the current block as a progress bar filled in that block's zone colour, with the block's name, its target and its time left, and the next block on a smaller line. The bar's fill SHALL show how much of the block has passed.

#### Scenario: Mid-block
- **WHEN** the rider is 3 minutes into a 10-minute sweet spot block at 180 W
- **THEN** the banner bar is about 30 % filled in that block's zone colour and reads like "Sweet spot 1 of 2 · 7:00 left · target 180 W"

### Requirement: Visible block change
When a workout enters a new block, the banner SHALL make the change visible: the new block's text SHALL slide in, and the bar SHALL flash briefly in the new zone's colour. The existing 3-2-1 countdown pulse before the change SHALL stay.

#### Scenario: Into a hard block
- **WHEN** an easy block ends and a VO2max block starts
- **THEN** the banner text slides to the new block and the bar flashes once in the VO2max zone colour, then settles into its progress fill
