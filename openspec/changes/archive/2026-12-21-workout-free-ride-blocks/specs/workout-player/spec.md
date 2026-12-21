## MODIFIED Requirements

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
