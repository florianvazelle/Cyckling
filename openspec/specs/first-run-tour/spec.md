# first-run-tour Specification

## Purpose

Guides a new rider through choosing their profile, connecting a trainer and, optionally, measuring their FTP on the first launch.

## Requirements

### Requirement: Tour on first launch
On a launch with no record of a finished tour, the app SHALL open on the "Who's riding?" screen as step 1 of the tour, whatever the number of profiles. An install whose profiles were saved before the tour existed SHALL count as toured. A benchmark run SHALL skip the tour.

#### Scenario: Fresh install
- **GIVEN** the app has never run on this device
- **WHEN** the app starts
- **THEN** "Who's riding?" opens with "Step 1 of 3", the "Rider" tile and "Add rider", and no Back button

#### Scenario: Existing install
- **GIVEN** profiles were saved by a version without the tour
- **WHEN** the app starts
- **THEN** the app opens as it did before (Home, or "Who's riding?" with 2+ profiles)

### Requirement: Account step cannot be left without a rider
During the tour, "Who's riding?" SHALL NOT show Back or "Manage profiles", and Esc SHALL do nothing on it. Picking a tile or saving a new rider SHALL make that rider active and continue the tour.

#### Scenario: Add yourself
- **WHEN** the rider adds "Anna" on step 1
- **THEN** Anna is active and the tour goes on to the next step that applies

### Requirement: Tour runs once
Once a rider has been picked or added on step 1, the tour SHALL be recorded as done and SHALL NOT start on later launches, even if steps 2 or 3 were skipped.

#### Scenario: Quit after step 1
- **GIVEN** the rider picked a profile on step 1 and closed the app on Devices
- **WHEN** the app starts again
- **THEN** it opens as a toured install

### Requirement: Devices step
After step 1, the tour SHALL open Devices as step 2 unless a trainer is connected. A remembered trainer that is not connected (off or out of range) SHALL still show the step. During the tour Devices SHALL show "Step 2 of 3" and a "Next" main action that continues the tour; Back and Esc SHALL return to step 1.

#### Scenario: No trainer yet
- **GIVEN** no trainer is connected, even if one is remembered from an earlier ride
- **WHEN** the rider finishes step 1
- **THEN** Devices opens with "Step 2 of 3" and "Next"

#### Scenario: Trainer known
- **GIVEN** a trainer is connected (the simulated trainer chosen this session counts)
- **WHEN** the rider finishes step 1
- **THEN** Devices is skipped

### Requirement: Optional FTP step
After the devices step, when the active profile's FTP is still the default, Home SHALL open with a "Step 3 of 3" dialog offering "Ramp test (20 min)", which starts the ramp test, and "Later", which closes it. Either answer, or Esc, SHALL end the tour on Home and count as an answer to the Home FTP reminder. With a set FTP the tour SHALL end on Home without the dialog.

#### Scenario: Take the test
- **WHEN** the rider presses "Ramp test (20 min)" on step 3
- **THEN** the ride opens with the ramp test selected

#### Scenario: FTP already set
- **GIVEN** the rider entered 250 W when adding their profile
- **WHEN** the tour reaches step 3
- **THEN** Home opens with no FTP dialog
