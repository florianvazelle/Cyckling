# ui-motion Specification

## Purpose
Defines how screens, modals, menus and HUD elements animate, so that every movement in the app is short, consistent and helpful, and can be turned off.

## Requirements

### Requirement: Shared timing and easing
Every UI animation SHALL use one of three durations: fast (about 0.12 s) for hover and press feedback, base (about 0.2 s) for state changes and exits, and slow (about 0.32 s) for screen and modal entrances. Entrances SHALL ease out and exits SHALL ease in. No UI animation SHALL last longer than 0.4 s, except a looping hint.

#### Scenario: Hovering a button
- **WHEN** the pointer moves onto a menu button
- **THEN** its hover state animates in within about 0.12 s

#### Scenario: Opening a modal
- **WHEN** a modal opens
- **THEN** it reaches its final size and opacity within about 0.32 s, decelerating as it settles

### Requirement: Screen transitions
Changing from one screen to another SHALL fade the old screen out to the navy base and fade the new one in, so the swap never shows an unstyled, half-built or flashing frame. The new screen's content SHALL enter with a short upward slide. The whole change SHALL take under 0.5 s, except opening the ride world, which takes as long as the world needs to load and shows the ride loading screen meanwhile.

#### Scenario: Opening Workouts from the main menu
- **WHEN** the rider chooses Workouts on the main menu
- **THEN** the menu fades to navy, the workouts screen fades in with its content sliding up into place, and no white, grey or half-built frame shows in between

#### Scenario: Leaving a ride
- **WHEN** the rider ends a ride and returns to the main menu
- **THEN** the change takes under 0.5 s, with no loading screen

### Requirement: Staggered content entrance
When a menu screen opens, its title band, its rows or cards and its footer SHALL appear one after another with a small delay between them (at most about 0.03 s per item, at most 0.25 s in all). The controls SHALL accept input as soon as the screen is shown, not only once the stagger ends.

#### Scenario: Long list
- **WHEN** the history screen opens with 40 saved rides
- **THEN** the visible rows appear in sequence, the whole stagger lasts no more than 0.25 s, and a click on the first row during the stagger opens that ride

### Requirement: Interaction states
Every button, chip, row and toggle SHALL show distinct normal, hovered, focused, pressed, selected and disabled states. Moving between these states SHALL animate rather than snap. A press SHALL give visible feedback within the first frame.

#### Scenario: Pressing a primary button
- **WHEN** the rider presses and holds the main action of a screen
- **THEN** the button shows its pressed state at once and returns to its hovered state when released

#### Scenario: Disabled control
- **WHEN** a button is disabled
- **THEN** it is visibly dimmed, shows no hover or press animation, and does nothing when clicked

### Requirement: Nothing pops in or out
Panels, cards, banners, messages and modals SHALL fade (and may slide or scale) when they appear or disappear, rather than appearing or vanishing in a single frame. Live HUD numbers SHALL update at once, without counting or tweening.

#### Scenario: HUD banner hides
- **WHEN** the context banner has nothing to show and hides
- **THEN** it fades out instead of vanishing

#### Scenario: Power changes
- **WHEN** power goes from 180 W to 240 W
- **THEN** the power number shows 240 at the next update, with no counting through the values in between

### Requirement: Reduced motion
When the rider's "Reduce motion" setting is on, screen transitions, staggers, slides, scales and tilts SHALL be skipped, and elements SHALL appear in their final state. Only fades of up to about 0.12 s and colour changes MAY remain.

#### Scenario: Reduce motion on
- **WHEN** "Reduce motion" is on and the rider opens a modal
- **THEN** the modal appears at full size in its final position, with at most a quick fade

#### Scenario: Zone change with reduce motion
- **WHEN** "Reduce motion" is on and a workout enters a new block
- **THEN** the banner changes to the new zone colour without sliding or flashing

### Requirement: Ride loading screen
While the ride world loads, the navy cover SHALL show the name of the route (or "Free ride" for a generated route), a progress bar and a short label for the current stage. The bar and the label SHALL move on at least once per stage while loading, so the app never looks frozen for the whole load.

#### Scenario: Opening Chianti in the browser
- **WHEN** the rider starts the Chianti route in the web build
- **THEN** the navy cover shows "Chianti", a progress bar and a stage label within the first second, and the bar fills in steps until the world is ready

#### Scenario: Fast computer
- **WHEN** the world loads in well under a second on a desktop
- **THEN** the loading screen may only flash by, and the ride opens with no extra wait added

#### Scenario: French
- **WHEN** the app language is French
- **THEN** the stage labels are shown in French and fit the 800×480 window

### Requirement: Ride appears complete
The loading screen SHALL stay up until the world, the rider and the HUD have been drawn at least once. It SHALL then fade away. The rider SHALL never see a half-built world, missing scenery or the stall of a first-frame shader compile.

#### Scenario: End of loading
- **WHEN** the last stage finishes
- **THEN** the loading screen fades out over the finished world and the HUD, and the first visible frames show no missing chunks or props

#### Scenario: Ride timer during loading
- **WHEN** the world is still loading
- **THEN** the ride does not start, record or move, and the trainer gets no grade until the loading screen has gone

### Requirement: Loading with reduced motion
With "Reduce motion" on, the loading screen SHALL show the same information. The progress bar SHALL jump straight to each new value, with no animated fill, and the screen SHALL disappear with at most a quick fade.

#### Scenario: Reduce motion on
- **WHEN** "Reduce motion" is on and the rider opens a ride
- **THEN** the bar jumps from stage to stage, and the screen clears with a fade of at most about 0.12 s
