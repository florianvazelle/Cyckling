# workout-import Specification

## Purpose

Lets riders bring structured workouts from other apps and coaches (.zwo, .erg, .mrc and .fit files) into Cyckling, check them in a preview, and keep them on the device.

## Requirements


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

### Requirement: Unreadable files are refused with a reason
The system SHALL refuse a file it cannot turn into at least one timed block, and SHALL say what is wrong in one plain line (unknown format, damaged file, no timed steps). Nothing SHALL be saved for a refused file.

#### Scenario: Damaged FIT file
- **WHEN** the rider picks a .fit file whose CRC does not match
- **THEN** a message says the file is damaged and nothing is added to the library

#### Scenario: Step without a time
- **WHEN** a .fit workout has a step that ends on a lap button press
- **THEN** that step is ridden as a 5-minute block and the preview says some steps were given a 5-minute length

### Requirement: Preview before saving
After a file is read, the system SHALL show a preview card with the workout name (editable), total time, training load, intensity, peak target in watts, the chart and the number of blocks, with "Save workout" as the primary action and "Cancel" as the secondary one. Nothing SHALL be stored until "Save workout" is pressed.

#### Scenario: Cancel the preview
- **WHEN** the rider imports a file and presses "Cancel" in the preview
- **THEN** the library is unchanged

#### Scenario: Save the preview
- **WHEN** the rider renames the workout to "Coach Tuesday" and presses "Save workout"
- **THEN** "Coach Tuesday" is listed under My workouts and is selected

### Requirement: Imported workouts are kept and can be deleted
Saved imported workouts SHALL be stored on the device, listed after a restart, ridden, favourited and shown with the same stats and chart as other workouts. Their blocks SHALL follow the current FTP. The rider SHALL be able to edit an imported workout in the workout editor, and to delete it after confirming.

#### Scenario: Import survives a restart
- **WHEN** the rider saves an imported workout and restarts the app
- **THEN** the workout is still listed under My workouts with the same blocks

#### Scenario: FTP change
- **GIVEN** an imported block at 90 % FTP
- **WHEN** the rider's FTP changes from 200 W to 250 W
- **THEN** the block is shown as 225 W

#### Scenario: Delete
- **WHEN** the rider deletes an imported workout and confirms
- **THEN** it is no longer listed and is removed from favourites
