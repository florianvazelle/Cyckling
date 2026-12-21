## MODIFIED Requirements

### Requirement: Parameterized templates
The system SHALL ship at least 12 workout templates covering Endurance, Tempo/Sweet Spot, Threshold, VO2max, Sprint, Climbing and Recovery, plus an FTP ramp test. Each template SHALL expose its parameters (such as repetitions, work and rest duration, work and rest intensity, warm-up length) with a default, minimum and maximum. A template block MAY be a free ride block, which has a fixed duration and no target; at least one bundled template SHALL contain one.

#### Scenario: Fractionné 30/30
- **WHEN** the user opens "Fractionné 30/30" and sets repetitions to 12 and work intensity to 125 %
- **THEN** the workout has 12 blocks of 30 s at 125 % FTP, each followed by a rest block

#### Scenario: Out-of-range parameter
- **WHEN** the user sets a parameter above its maximum
- **THEN** the value is limited to the maximum

#### Scenario: Free ride block in a template
- **WHEN** the user opens "Free Ride + Sweet Spot" and sets the free ride length to 30 min
- **THEN** the workout has a warm-up, a 30 min free ride block, then the sweet spot intervals and a cool-down

### Requirement: Computed duration, intensity and load
For any parameter values, the system SHALL compute the total duration, the intensity factor (normalized power of the targets divided by FTP) and TSS, update them as parameters change, and show every block's target in watts from the profile FTP. A free ride block SHALL count as 50 % FTP in the intensity and TSS, SHALL be left out of the peak target, and SHALL read "free ride" in place of watts.

#### Scenario: Steady hour at FTP
- **WHEN** a workout is a single 60-minute block at 100 % FTP
- **THEN** its duration is 60 min, IF 1.00 and TSS 100

#### Scenario: Targets in watts
- **GIVEN** an FTP of 250 W
- **WHEN** a block targets 90 % FTP
- **THEN** it is shown as 225 W

#### Scenario: Free ride block in the block list
- **GIVEN** an FTP of 200 W
- **WHEN** a workout has a 20 minute free ride block then a 10 minute block at 90 %
- **THEN** the block list reads "20:00 free ride" then "10:00 at 180 W", and the peak target is 180 W
