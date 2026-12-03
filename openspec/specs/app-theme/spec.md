# app-theme Specification

## Purpose

Defines the shared look and feel of every screen, so the app reads clearly from the saddle and works on desktops, tablets and phones.

## Requirements

### Requirement: One visual language
Every screen SHALL use the shared theme: a deep navy base, borderless panels that get their depth from fill contrast and a hard offset shadow, light text, a muted colour for secondary text, a bold brand green for chrome (title bands, selected and focused rows), green for connected or ready states, red for errors, and one yellow accent used only for the main action of the screen. Primary buttons and title bands SHALL have a slight slant; other controls SHALL stay square to the screen.

#### Scenario: One primary action
- **WHEN** any screen is shown
- **THEN** at most one button uses the yellow accent, and it is the screen's main action

#### Scenario: Status colours
- **WHEN** a device is connected
- **THEN** its status reads "Connected" in the green status colour

#### Scenario: No outlines
- **WHEN** any panel, card or list row is shown at rest
- **THEN** it has no outline border; only the focused control shows an outline

### Requirement: Readable numbers
Live and summary numbers SHALL use tabular figures with the unit as a smaller suffix sitting on the number's baseline and a small label above, so values don't jiggle as they change.

#### Scenario: Power changes
- **WHEN** power goes from 199 W to 200 W during a ride
- **THEN** the digits keep the same width and the unit stays in place

#### Scenario: Unit on the baseline
- **WHEN** power is shown at its large focal size
- **THEN** the bottom of the "W" lines up with the bottom of the digits, not below them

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

### Requirement: Two typefaces
The app SHALL bundle its fonts and use exactly two families: a heavy condensed display face, set in upper case, for screen titles, buttons, section headings and HUD numbers, and a sans-serif text face for body text, captions and list details. Text SHALL use a fixed type scale shared by every screen. Both fonts SHALL cover French accented characters and work without a network connection.

#### Scenario: Screen title
- **WHEN** any menu screen is shown
- **THEN** its title is in the display face, in upper case, and is the largest text on the screen

#### Scenario: French text
- **WHEN** the language is French and a button reads "Équipements"
- **THEN** the accented capital is drawn in the display face, not a fallback font

#### Scenario: Offline
- **WHEN** the app starts with no network connection
- **THEN** every screen uses the bundled fonts

### Requirement: Screen frame
Every menu screen SHALL have a title band at the top and a footer at the bottom. The footer SHALL hold Back (with its key hint) on the left and the screen's main action, if any, on the right. Content SHALL sit between them in a centred column with a maximum width, and SHALL scroll inside that column when it is too tall, so the title band and footer stay in place.

#### Scenario: Long settings screen
- **WHEN** the profile screen is taller than an 800×480 window
- **THEN** its settings scroll while the title band and the footer with Back stay visible

#### Scenario: Wide window
- **WHEN** a list screen is shown in a 2560×1440 window
- **THEN** its content stays in a centred column instead of stretching across the full width

### Requirement: Themed modals
Every confirmation, notice and choice SHALL open as a themed modal in the app's style, never a system-style dialog window. A modal SHALL have a title band, a body and a row of buttons, shown over a dimmed shade that blocks the screen behind it. Esc and Back SHALL close it in the same way as its cancel choice. Where closing without choosing has its own meaning, that meaning SHALL be kept.

#### Scenario: Deleting a ride
- **WHEN** the rider chooses Delete on a saved ride
- **THEN** a themed modal asks to confirm, with the destructive button in red and Cancel beside it

#### Scenario: Esc on the recovery modal
- **WHEN** the unfinished-ride modal is shown on launch and the rider presses Esc
- **THEN** the modal closes, nothing is saved or discarded, and the ride is offered again on the next launch

### Requirement: Keyboard navigation in menus
On every screen except the ride screen, the arrow keys and Tab SHALL move focus between controls. Enter or Space SHALL activate the focused control, and Esc SHALL go back, or close the open modal first. The focused control SHALL show a clear brand-green focus state. When a menu screen opens, its first control or its main action SHALL be focused. The bottom of each menu screen SHALL show hints for these keys.

#### Scenario: Main menu with the keyboard
- **WHEN** the main menu opens and the rider presses Down twice and then Enter
- **THEN** focus moves down two buttons, each focused button visibly highlighted, and Enter opens that button's screen

#### Scenario: Esc goes back
- **WHEN** the rider presses Esc on the workouts screen with no modal open
- **THEN** the app goes back to the main menu

#### Scenario: Ride screen unchanged
- **WHEN** the rider presses the Up arrow on the ride screen
- **THEN** the ride's harder key binding acts and no button takes focus
