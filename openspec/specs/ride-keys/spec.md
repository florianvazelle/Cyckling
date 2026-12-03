# ride-keys Specification

## Purpose

Defines the keys that work during a ride, how the rider finds them, and how a page-turner remote or a touch screen does the same things.

## Requirements

### Requirement: Harder and easier keys
During a ride, Up and Page Up SHALL be the "harder" key and Down and Page Down the "easier" key, each doing the same thing: shift one gear while virtual shifting is in use; otherwise change the simulated rider's effort by 10 W with the simulated trainer; otherwise act as the HUD's trainer-side + and − (workout intensity, ERG target or resistance level). A handlebar controller's + and − SHALL follow the same rule. Holding a key SHALL repeat it.

#### Scenario: Page-turner in an ERG ride
- **WHEN** the rider presses Page Down on a remote during an indoor ERG ride at 150 W without virtual shifting
- **THEN** the ERG target becomes 140 W, exactly as pressing Down does

#### Scenario: Route ride with virtual shifting
- **WHEN** virtual shifting is in use and the rider presses Up
- **THEN** the gear goes up by one, exactly as pressing Page Up does

#### Scenario: Keys work with a button focused
- **WHEN** the rider has just clicked a HUD button and presses Down
- **THEN** the ride action runs and focus does not move between buttons

#### Scenario: Controller matches the keys
- **WHEN** a workout runs on the simulated trainer without virtual shifting and the rider presses + on a controller
- **THEN** the simulated effort rises by 10 W, exactly as pressing Up does

### Requirement: Key list
During a ride, pressing "?" or the HUD's "?" button SHALL open a card listing every ride key with what it does in plain words, closed by Esc, "?" again or its Close button. The list SHALL be built from the same table the key handling uses, so a key cannot be handled without being listed.

#### Scenario: Opening the list
- **WHEN** the rider presses "?" during a ride
- **THEN** a card lists Up / Page Up, Down / Page Down, Space, L, V and "?" with their actions, and the ride keeps recording

### Requirement: Touch equivalents
Every ride key's action SHALL also have an on-screen button. On a touch screen, the HUD SHALL hide key names from its hints and hide the "?" button.

#### Scenario: Tablet
- **WHEN** a ride is shown on a touch screen
- **THEN** the hints read like "− +: your effort" with no key names, and harder/easier can be done with the HUD's − and + buttons

### Requirement: Pause and lap keys
During a ride, Space SHALL pause a recording ride and resume a paused one, and L SHALL mark a new lap while recording. No key SHALL finish the ride. Any ride key SHALL also bring back the HUD controls when they are hidden.

#### Scenario: Pausing from the keyboard
- **WHEN** the ride is recording and the rider presses Space
- **THEN** the ride pauses, and pressing Space again resumes it

#### Scenario: Marking a lap
- **WHEN** the ride is recording on lap 2 and the rider presses L
- **THEN** the lap card shows lap 3 starting at 0:00

#### Scenario: Before the start
- **WHEN** the ride has not started and the rider presses Space or L
- **THEN** nothing is recorded and the ride still waits for the first pedal stroke
