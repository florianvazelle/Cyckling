# workout-player Specification

## Purpose

Runs a structured workout on the trainer: it sets the ERG target for each block, lets the rider ride short efforts on feel, accepts in-ride adjustments, and records each block as a lap.

## Requirements


### Requirement: ERG targets per block
While a workout ride is recording with its ERG switch on, the system SHALL set the trainer to ERG with the current block's target (% FTP × profile FTP, adjusted by the intensity offset). Ramp blocks SHALL move the target linearly over the block. Workout time SHALL advance only while the ride is recording, not while it is paused.

#### Scenario: Block change
- **GIVEN** FTP 200 W and a workout of 5 min at 50 % then 3 min at 110 %
- **WHEN** the ride reaches 5 min of workout time
- **THEN** the trainer target changes from 100 W to 220 W

#### Scenario: Pause holds the workout
- **WHEN** the rider pauses the ride for 2 minutes in the middle of a block
- **THEN** the block's remaining time is the same after resuming

### Requirement: Short efforts on feel
Blocks shorter than 40 s with a target above 100 % FTP SHALL be ridden on feel: the system SHALL release ERG for the block, drive the trainer by the road grade and the virtual gears, and follow the ERG switch again for the next block.

#### Scenario: 15-second sprint
- **WHEN** the workout reaches a 15 s block at 200 % FTP with ERG on
- **THEN** ERG is released during that block, the rider can shift gears, and ERG is set again for the following block

### Requirement: Live workout display
During a workout ride, the system SHALL show the workout name, current and next block with their targets in watts, time left in the block and in the workout, target versus actual power, and a profile graph of all blocks with the current position.

#### Scenario: Next block shown
- **WHEN** the rider is in a warm-up block followed by a 3-minute block at 110 %
- **THEN** the next block is shown as "3:00 at 220 W" for an FTP of 200 W

### Requirement: In-ride adjustments
The system SHALL let the rider skip the current block, extend the current block by one minute, and change the intensity offset in 5 % steps between -50 % and +50 %. While gears are in use, the HUD's − and + pair SHALL shift gears; the intensity offset is kept and applies again once ERG drives the trainer.

#### Scenario: Intensity offset
- **GIVEN** a block target of 200 W
- **WHEN** the rider sets the offset to -10 %
- **THEN** the trainer target becomes 180 W

#### Scenario: Skip block
- **WHEN** the rider skips a block with 2 minutes left
- **THEN** the next block starts immediately and a new lap begins

#### Scenario: Offset kept while on gears
- **GIVEN** the intensity offset is -10 % and the rider turns ERG off
- **WHEN** the rider turns ERG back on during a 200 W block
- **THEN** the trainer target is 180 W

### Requirement: Laps per block and completion
Each workout block SHALL start a new lap of the ride. When the last block ends, the system SHALL tell the rider the workout is complete and finish the ride, showing the summary with save, discard and export.

#### Scenario: Laps in the export
- **WHEN** a workout with 7 blocks is completed and exported
- **THEN** the ride has 7 laps

### Requirement: Workout ERG switch
A workout ride SHALL offer an ERG switch on the HUD, on at the start of every workout whatever its last state. While it is off, the trainer SHALL be driven by the road grade and the virtual gears as on a free ride, and the HUD SHALL keep showing the block's target watts as a guide. Turning it back on SHALL set the current block's target again.

#### Scenario: Every workout starts in ERG
- **GIVEN** the rider turned ERG off in their last workout
- **WHEN** they start a workout
- **THEN** the ERG switch is on and the trainer receives the first block's target

#### Scenario: Riding the targets on gears
- **WHEN** the rider turns ERG off during a 200 W block on a 5 % climb
- **THEN** the trainer's resistance follows the climb and the gear, and the power tile still shows the 200 W target

#### Scenario: Back to ERG
- **WHEN** the rider turns ERG back on in the middle of a 200 W block
- **THEN** the trainer receives a target of 200 W

### Requirement: Free ride blocks
A workout block marked as free ride SHALL have no target: the trainer SHALL be driven by the road grade and the virtual gears for the block, whatever the ERG switch, and the next block with a target SHALL follow the ERG switch again. During the block the ERG switch SHALL show off and be locked, then show the rider's choice again. The HUD SHALL name the block "free ride" with no target and no status chip, and the workout graph SHALL draw it as a wave in its own colour.

#### Scenario: Free ride block in a Zwift workout
- **WHEN** the workout reaches a 10 minute free ride block with ERG on
- **THEN** the trainer follows the road and the gear during the block, and receives the next block's target when it starts

#### Scenario: Banner during a free ride block
- **WHEN** the rider is 2 seconds into a 10 minute free ride block
- **THEN** the banner reads "free ride · 9:58 left" with no target watts, and no status chip shows

#### Scenario: Free ride block coming next
- **WHEN** the block after the current one is a 10 minute free ride block
- **THEN** the next line reads "Next: 10:00 free ride", with no watts

#### Scenario: Free ride block on the graph
- **WHEN** a workout with a free ride block is shown on the library chart, a mini chart or the ride chart
- **THEN** the free ride block is drawn as a wave around half the FTP line's height, in the free ride colour, not as a flat bar in a power zone colour

#### Scenario: ERG switch locked during a free ride block
- **GIVEN** the rider has ERG on
- **WHEN** the workout reaches a free ride block
- **THEN** the ERG switch shows off and cannot be toggled, and when the next block starts it shows on again and the trainer receives that block's target

#### Scenario: Short sprint still on feel
- **WHEN** the workout reaches a 15 s block at 200 % FTP
- **THEN** the banner still reads "on feel" and the status "On feel", as before
