## MODIFIED Requirements

### Requirement: Supported workout files
The system SHALL read workout files in the Zwift (.zwo), ERG (.erg), MRC (.mrc) and FIT workout (.fit) formats into timed blocks with targets in % FTP. Steady, ramp and repeated blocks SHALL be kept. A Zwift FreeRide block SHALL be kept as a free ride block with no target, counted at 50 % FTP in the workout's graph, intensity and TSS. Targets given in watts SHALL be converted with the FTP stated in the file, or with the profile FTP when the file states none.

#### Scenario: Zwift intervals
- **WHEN** a .zwo file holds a 600 s warm-up from 0.50 to 0.75 and IntervalsT with Repeat 5, OnDuration 60 at 1.20, OffDuration 60 at 0.50
- **THEN** the workout has a 600 s ramp from 50 % to 75 % followed by 5 pairs of 60 s at 120 % and 60 s at 50 %

#### Scenario: Zwift free ride
- **WHEN** a .zwo file holds a FreeRide block with Duration 600
- **THEN** the workout has a 600 s free ride block with no target, drawn and counted at 50 % FTP

#### Scenario: ERG file in watts
- **GIVEN** an .erg file with FTP=200 in its header
- **WHEN** its course data goes from minute 0 at 100 W to minute 10 at 100 W, then from minute 10 at 200 W to minute 15 at 200 W
- **THEN** the workout has a 600 s block at 50 % and a 300 s block at 100 %

#### Scenario: MRC file
- **WHEN** an .mrc file goes from minute 0 at 50 to minute 5 at 75
- **THEN** the workout has a 300 s ramp from 50 % to 75 %

#### Scenario: FIT workout with a repeat
- **WHEN** a .fit workout file has a 300 s power step at 60 %, a 120 s step at 105 %, a 120 s step at 55 % and a repeat step "repeat from step 2, 4 times"
- **THEN** the workout has the 300 s block and 4 pairs of the 120 s blocks, and takes its name from the file's workout name
