## MODIFIED Requirements

### Requirement: Control and mode card
The HUD SHALL show the ride controls (pause or resume, lap, finish) with Finish at the end of the row, set apart from Lap. Trainer-side adjustments SHALL be one − and + pair whose label always states what it changes now: the gear while gears are in use, else the workout intensity during a workout. A workout SHALL add an ERG switch to the card; free rides and real road rides SHALL have none. With the simulated trainer, a separate pair labelled "Your effort" SHALL change the simulated rider's cadence in rpm, with the Up and Down key hint on the same row (no key hint on touch screens). The card SHALL start with a muted line naming the trainer and its state ("Not connected" when there is none); no separate trainer card SHALL be shown.

#### Scenario: Gear on a free ride
- **WHEN** a free ride runs on a controllable trainer
- **THEN** the pair's label reads like "Gear 12/24", + shifts up one gear, and no ERG switch is shown

#### Scenario: Virtual shifting wins
- **WHEN** the rider turns the workout's ERG switch off, so gears are in use
- **THEN** the pair's label reads like "Gear 12/24" and + shifts up one gear

#### Scenario: Changing ERG target
- **WHEN** the rider turns the workout's ERG switch back on
- **THEN** the trainer receives the block's target and the pair's label reads like "Intensity +0 %"

#### Scenario: Workout intensity
- **WHEN** a workout is in progress on a controllable trainer with ERG on
- **THEN** the pair's label reads like "Intensity +5 %" and + raises the intensity by 5 %

#### Scenario: Simulated trainer
- **WHEN** a ride uses the simulated trainer
- **THEN** a pair labelled "Your effort" changes the simulated cadence by 5 rpm, separate from the trainer-side pair, and the Up and Down keycaps sit on that row

#### Scenario: Power meter only
- **WHEN** a free ride runs on a power-only source
- **THEN** the trainer-side pair is not shown

#### Scenario: Trainer status in the card
- **WHEN** a ride starts with no trainer connected
- **THEN** the action card's first line reads "Not connected" beside the Reconnect button, and no other card shows the trainer

### Requirement: On feel shown on the HUD
During a workout block ridden on feel or a free ride block, the metrics card SHALL show a clear "On feel" badge in place of a watt target, so the rider knows the trainer has let go and to ride by effort on their gears. The badge SHALL go away when the block ends.

#### Scenario: Short sprint
- **WHEN** a 30 s block at 150 % FTP starts
- **THEN** the metrics card shows "On feel" and no target watts until the next block starts, and the gear is shown

#### Scenario: Free ride block
- **WHEN** a free ride block starts in a workout
- **THEN** the metrics card shows "On feel" and no target watts until the next block starts
