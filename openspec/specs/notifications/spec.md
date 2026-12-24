# notifications Specification

## Purpose

Short, transient messages that tell the rider what just happened, such as an import that worked, a save that failed or a trainer that dropped. They look and behave the same on every screen.

## Requirements

### Requirement: Kinds of notification
Every notification SHALL have one kind: ok (an action worked or good news), info (a neutral note), warn (something needs attention but nothing failed) or error (an action failed). Each kind SHALL have its own theme colour and icon, so the kind can be told apart without relying on colour alone.

#### Scenario: Successful import
- **WHEN** the rider imports a map pack and the import works
- **THEN** "Imported the map pack <name>." is shown as an ok notification, in the ok colour with the ok icon

#### Scenario: Failed import
- **WHEN** the rider imports a file that is not a usable map pack
- **THEN** the refusal message is shown as an error notification, in the error colour with the error icon

### Requirement: One notification at a time
The system SHALL show at most one notification. A new notification SHALL replace the one on screen. A notification identical in text and kind to the one shown SHALL restart its lifetime instead of appearing again.

#### Scenario: Two results in a row
- **WHEN** an ok notification is showing and an error notification is raised
- **THEN** only the error notification is shown

### Requirement: Lifetime
Ok and info notifications SHALL disappear by themselves after about 3 seconds, or after a shorter time the caller asks for. Warn and error notifications SHALL stay until the rider dismisses them (by click, tap or the cancel key while no modal is open) or a newer notification replaces them.

#### Scenario: Ok fades away
- **WHEN** an ok notification is shown and the rider does nothing
- **THEN** it is gone about 3 seconds later

#### Scenario: Error stays
- **WHEN** an error notification is shown and the rider does nothing for 10 seconds
- **THEN** it is still shown

#### Scenario: Short note
- **WHEN** the rider changes the camera view during a ride
- **THEN** the view's name is shown as an info notification for about 2 seconds

### Requirement: App-wide layer
Notifications SHALL be drawn above every screen and survive a change of screen. A warn or error notification raised just before a screen change SHALL still show on the new screen. Notifications SHALL never take clicks or touches meant for the screen outside their own box.

#### Scenario: Trainer drops in a menu
- **WHEN** the trainer disconnects while the rider is on the main menu
- **THEN** a notification says it disconnected, on the main menu

#### Scenario: Clicks pass by
- **WHEN** a notification is showing and the rider clicks a button outside it
- **THEN** the button is pressed

### Requirement: Placement
A notification SHALL sit centred near the bottom of the window, above the screen's footer buttons and, during a ride, inside the space of the old HUD message line, without covering HUD cards. At the smallest supported window (593×356 logical) its text SHALL wrap and stay inside the window.

#### Scenario: Small window
- **WHEN** a long error notification is shown in a 593×356 window
- **THEN** it wraps onto several lines, stays inside the window and does not cover the footer buttons

#### Scenario: Ride HUD
- **WHEN** "Hold to finish" is shown during a ride
- **THEN** it shows where the HUD message line was, and no HUD card is covered

### Requirement: Motion
A notification SHALL fade in when shown and fade out when it goes, never appearing or vanishing in a single frame. With reduced motion on, it SHALL fade only, without sliding.

#### Scenario: Fade out
- **WHEN** an ok notification reaches the end of its lifetime
- **THEN** it fades out

### Requirement: Screen readers
A notification SHALL be announced by a screen reader when it is shown: error and warn notifications assertively, ok and info politely.

#### Scenario: Announced error
- **WHEN** an error notification is shown with a screen reader running
- **THEN** the screen reader reads its text

### Requirement: Results go to notifications, validation stays inline
The result of an action the rider took (import, save, delete, export, "FTP set", a refused tap on the route editor map) and app events (trainer messages, ride notes) SHALL be shown as notifications. A form's validation message SHALL stay next to the form until the input is fixed, and SHALL NOT be shown as a notification.

#### Scenario: GPX import
- **WHEN** the rider imports a GPX file
- **THEN** the result is shown as a notification and the routes screen has no message label of its own

#### Scenario: FTP out of range
- **WHEN** the rider types an FTP of 700 W in the profile
- **THEN** the range message stays beside the field and no notification is raised
