# demo-mode Specification

## Purpose

Lets anyone try a real ride in a few minutes without a trainer, and shows how well this computer runs it, without touching the rider's history.

## Requirements


### Requirement: Demo choices
Home SHALL offer "Try the demo", which opens a card with 3 choices as selectable rows: a free ride, a workout and a climb, and one primary "Start demo" button. The workout SHALL be a bundled workout of at least 15 minutes and the climb a bundled climbing route.

#### Scenario: Opening the demo
- **WHEN** the user presses "Try the demo" on Home
- **THEN** a card shows Free ride, a workout and a climb, with Start demo and Cancel

### Requirement: Demo ride
Starting the demo SHALL switch to the simulated trainer, start recording at once, and make the simulated rider pedal at 85 rpm in the gear whose power on the flat is closest to 70 % of FTP, without any key press. The rider SHALL still be able to change the cadence and the gear and use every HUD control.

#### Scenario: Hands-off demo
- **WHEN** the user starts the free ride demo and touches nothing
- **THEN** the ride records, cadence shows 85 rpm, power on the flat shows about 70 % of FTP and the rider moves along the road

### Requirement: Demo length and end card
A demo ride SHALL end by itself after 15 minutes of moving time, or when the rider presses Finish. It SHALL then show the ride report with a note that it was a demo and the measured average frame rate and graphics preset, and only Done as its action. A demo ride SHALL never be saved to the history.

#### Scenario: Demo ends
- **WHEN** a demo ride reaches 15 minutes
- **THEN** the report shows the 4 big numbers and a note like "Demo finished · 57 fps on average at Medium graphics", with Done

#### Scenario: Not saved
- **WHEN** the rider presses Done after a demo
- **THEN** Home is shown and the history count is unchanged
