# ftp-test Specification

## Purpose

Lets a rider find their FTP with the ramp test and put it in the profile in one tap, and reminds riders who still use the default FTP, without nagging.

## Requirements

### Requirement: Ramp test ends on failure
During the ramp test's steps, the system SHALL end the test when recorded power stays under 80 % of the step target for 10 recorded seconds in a row (no power counts as 0 W). The workout SHALL then go to its cool-down, start a new lap, and tell the rider the test is over. The number of steps SHALL NOT be a parameter.

#### Scenario: Rider cracks
- **GIVEN** a ramp test at step target 300 W
- **WHEN** the rider's power stays under 240 W for 10 recorded seconds
- **THEN** the cool-down block starts, a new lap begins, and the HUD says "Ramp test over. Cool down, then press Finish."

#### Scenario: Short dip
- **WHEN** power drops under 80 % of the step target for 6 seconds and then recovers
- **THEN** the test goes on

#### Scenario: Warm-up is not judged
- **WHEN** power is 0 W for 30 seconds during the ramp test warm-up
- **THEN** the test does not end

### Requirement: FTP estimate on the report
The report of a ramp test ride with at least 60 seconds of power SHALL show a result card with the estimated FTP (75 % of the best 60-second average power, rounded to the watt), the line "75 % of your best minute (N W)", and the difference from the current profile FTP.

#### Scenario: Result after the test
- **GIVEN** a profile FTP of 200 W
- **WHEN** a ramp test ride whose best minute averages 325 W is shown
- **THEN** the card shows "Estimated FTP 244 W", "75 % of your best minute (325 W)" and "+44 W from your current FTP (200 W)"

#### Scenario: Other rides
- **WHEN** the report of a free ride or another workout is shown
- **THEN** there is no FTP result card

### Requirement: Use as FTP is optional
The FTP result card SHALL offer "Use as FTP", which saves the estimate as the profile FTP and then shows it was set. Nothing SHALL change the profile FTP unless the rider presses it; an estimate outside the allowed FTP range SHALL be refused with the range message.

#### Scenario: Rider accepts
- **WHEN** the rider presses "Use as FTP" on a 244 W estimate
- **THEN** the profile FTP is 244 W and the button is replaced by "FTP set to 244 W"

#### Scenario: Rider ignores it
- **WHEN** the rider saves the ride without pressing "Use as FTP"
- **THEN** the profile FTP is unchanged

### Requirement: Default FTP nudge
Home SHALL show "Your FTP is still the default" with "Ramp test (20 min)" and "Later" when the profile FTP equals the default and at least 2 rides are saved. "Ramp test (20 min)" SHALL start the ramp test with its default settings. Either button SHALL hide the nudge until 5 more rides are saved; after 3 answers it SHALL not come back, and never once the FTP differs from the default.

#### Scenario: Second ride saved
- **GIVEN** the profile FTP is 200 W and 2 rides are saved
- **WHEN** Home opens
- **THEN** the nudge is shown

#### Scenario: Later
- **GIVEN** the rider pressed "Later" with 2 rides saved
- **WHEN** Home opens with 6 rides saved
- **THEN** no nudge is shown, and it is shown again once 7 rides are saved

#### Scenario: Three times at most
- **GIVEN** the rider answered the nudge 3 times
- **WHEN** Home opens with the FTP still at the default
- **THEN** no nudge is shown

#### Scenario: FTP changed
- **WHEN** the profile FTP is 250 W
- **THEN** no nudge is shown
