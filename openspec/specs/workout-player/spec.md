# workout-player Specification

## Purpose

Runs a structured workout on the trainer: it sets the ERG target for each block, lets the rider ride short efforts on feel, accepts in-ride adjustments, and records each block as a lap.

## Requirements

### Requirement: ERG targets per block
While a workout ride is recording, the system SHALL set the trainer to ERG with the current block's target (% FTP × profile FTP, adjusted by the intensity offset). Ramp blocks SHALL move the target linearly over the block. Workout time SHALL advance only while the ride is recording, not while it is paused.

#### Scenario: Block change
- **GIVEN** FTP 200 W and a workout of 5 min at 50 % then 3 min at 110 %
- **WHEN** the ride reaches 5 min of workout time
- **THEN** the trainer target changes from 100 W to 220 W

#### Scenario: Pause holds the workout
- **WHEN** the rider pauses the ride for 2 minutes in the middle of a block
- **THEN** the block's remaining time is the same after resuming

### Requirement: Short efforts on feel
Blocks shorter than 40 s with a target above 100 % FTP SHALL be ridden on feel: the system SHALL release ERG for the block (resistance level mode) and restore ERG for the next block.

#### Scenario: 15-second sprint
- **WHEN** the workout reaches a 15 s block at 200 % FTP
- **THEN** ERG is released during that block and set again for the following block

### Requirement: Live workout display
During a workout ride, the system SHALL show the workout name, current and next block with their targets in watts, time left in the block and in the workout, target versus actual power, and a profile graph of all blocks with the current position.

#### Scenario: Next block shown
- **WHEN** the rider is in a warm-up block followed by a 3-minute block at 110 %
- **THEN** the next block is shown as "3:00 at 220 W" for an FTP of 200 W

### Requirement: In-ride adjustments
The system SHALL let the rider skip the current block, extend the current block by one minute, and change the intensity offset in 5 % steps between -50 % and +50 %.

#### Scenario: Intensity offset
- **GIVEN** a block target of 200 W
- **WHEN** the rider sets the offset to -10 %
- **THEN** the trainer target becomes 180 W

#### Scenario: Skip block
- **WHEN** the rider skips a block with 2 minutes left
- **THEN** the next block starts immediately and a new lap begins

### Requirement: Laps per block and completion
Each workout block SHALL start a new lap of the ride. When the last block ends, the system SHALL tell the rider the workout is complete and finish the ride, showing the summary with save, discard and export.

#### Scenario: Laps in the export
- **WHEN** a workout with 7 blocks is completed and exported
- **THEN** the ride has 7 laps
