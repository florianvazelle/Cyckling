# Spec Delta

## Purpose

Defines the shared look and feel of every screen, so the app reads clearly from the saddle and works on desktops, tablets and phones.

## ADDED Requirements

### Requirement: One visual language
Every screen SHALL use the shared theme: warm dark panels with rounded corners, light text, a muted colour for secondary text, green for connected or ready states, red for errors, and one accent colour used only for the main action of the screen.

#### Scenario: One primary action
- **WHEN** any screen is shown
- **THEN** at most one button uses the accent colour, and it is the screen's main action

#### Scenario: Status colours
- **WHEN** a device is connected
- **THEN** its status reads "Connected" in the green status colour

### Requirement: Readable numbers
Live and summary numbers SHALL use tabular figures with the unit as a smaller suffix and a small label above, so values don't jiggle as they change.

#### Scenario: Power changes
- **WHEN** power goes from 199 W to 200 W during a ride
- **THEN** the digits keep the same width and the unit stays in place

### Requirement: Touch and keyboard
Every interactive control SHALL be at least 44×44 px at a 1280×720 window. Every ride action available by keyboard SHALL also have an on-screen button.

#### Scenario: Riding on a tablet
- **WHEN** a ride is shown on a touch screen
- **THEN** power up/down, pause, lap and finish can all be done by tapping

### Requirement: Responsive layouts
Screens SHALL adapt to the window instead of dropping features. Below 900 px width or 560 px height they SHALL switch to a compact layout, and every screen SHALL be usable at 800×480 without overlapping controls.

#### Scenario: Short window
- **WHEN** the window is 800×480
- **THEN** every screen shows all its controls with none overlapping
