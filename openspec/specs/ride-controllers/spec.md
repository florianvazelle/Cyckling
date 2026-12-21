# ride-controllers Specification

## Purpose

Lets the rider pair a Bluetooth ride controller (Zwift Click, Click v2, Ride or Play) and use its buttons to shift and to change the ride's targets without touching the screen.

## Requirements


### Requirement: Pairing a controller
The devices screen SHALL offer a ride controller slot beside the trainer and heart rate strap. Scanning for it SHALL find devices advertising the Zwift controller service, connect the one the user picks, remember it like the other devices, and show it as connected. A device without the Zwift controller service SHALL be refused with a message.

#### Scenario: Pairing a Zwift Click
- **WHEN** the user presses Connect on the controller card and picks a Zwift Click
- **THEN** the card shows the Click as connected, and Reconnect is offered for it in a later session

#### Scenario: Not a controller
- **WHEN** the device picked for the controller slot exposes no Zwift controller service
- **THEN** the user is told it is not a ride controller and it is disconnected

### Requirement: Controller handshake
After connecting, the system SHALL subscribe to the controller's notifications and write the "RideOn" handshake to it, without any Zwift account or online service. When the controller answers as a Click v2, the system SHALL also send the Click v2 start command.

#### Scenario: Handshake on connect
- **WHEN** a controller connects
- **THEN** the bytes "RideOn" are written to its command characteristic

### Requirement: Button decoding
The system SHALL decode Zwift Click (+ and −), Zwift Ride (button bit map) and Zwift Play (per-side buttons) notifications into button presses, and SHALL act once per press: a button held down across several notifications counts once, and releasing it does nothing.

#### Scenario: Click plus pressed and held
- **WHEN** a Click sends two notifications with + pressed, then one with nothing pressed
- **THEN** exactly one shift-up press is reported

#### Scenario: Ride shifter
- **WHEN** a Zwift Ride reports its right shift-down button pressed
- **THEN** a shift-down press is reported

### Requirement: Button actions
Shift-up and shift-down buttons SHALL shift virtual gears when gears are in use, and otherwise act as + and −. Up/Y buttons SHALL act as + and down/B buttons as −. + and − SHALL do what the HUD's own − and + do in that ride: the gear while gears are in use, the workout intensity in a workout with ERG on, or the simulated trainer's cadence.

#### Scenario: Click in an ERG ride
- **WHEN** the rider presses + on a Click during a free ride on a controllable trainer, which no longer has an ERG mode
- **THEN** the gear goes up by one

#### Scenario: Click in a workout
- **WHEN** the rider presses − on a Click during a workout with ERG on
- **THEN** the workout intensity drops by 5 %

#### Scenario: Click in a workout with ERG off
- **WHEN** the rider presses − on a Click during a workout with ERG off
- **THEN** the gear goes down by one

### Requirement: Controller drops
A controller that disconnects SHALL be reported to the user and SHALL NOT stop or change the ride.

#### Scenario: Battery dies mid-ride
- **WHEN** the controller disconnects while a ride is recording
- **THEN** the recording continues and the user is told the controller disconnected
