# Spec Delta

## MODIFIED Requirements

### Requirement: Device cards
The devices screen SHALL show a "My devices" section with one card per slot (trainer, heart rate strap, ride controller). Each card SHALL show the device's name, a status line coloured by state, what it supports (for example "ERG and simulation supported" or "Power only"), and its action: Disconnect for a connected device, or Reconnect for a remembered one. A slot with no device SHALL read "Not connected" and point to Search; cards SHALL NOT have their own Connect button. The screen SHALL show a banner when the trainer is connected and ready. While a search runs, the nearby devices list SHALL be shown even when empty and SHALL read "Wake it by turning the pedals, then pick it from the list."

#### Scenario: Ready banner
- **WHEN** a controllable trainer connects
- **THEN** its card reads "Connected" with "ERG and simulation supported", and a banner says the trainer is ready

#### Scenario: Wake hint while scanning
- **WHEN** a search runs on a desktop or Android build and no device has been found yet
- **THEN** the nearby devices list is shown with "Wake it by turning the pedals, then pick it from the list."

#### Scenario: Empty slot
- **WHEN** no heart rate strap is connected or remembered
- **THEN** the heart rate card reads "Not connected" with no Connect button

### Requirement: Show all devices
The devices screen SHALL offer a "Show all devices" switch, saved on the device. When it is on, a search SHALL list every named nearby device, not only those advertising a service the app uses. A picked device that turns out to expose none of the app's services SHALL still be refused with a message saying what it is not.

#### Scenario: Trainer that hides its services
- **WHEN** "Show all devices" is on and a trainer advertises only its name
- **THEN** it appears in the nearby devices list as unknown, and choosing it connects it as the trainer once its services are read

#### Scenario: Not a trainer
- **WHEN** "Show all devices" is on and the user picks a device with none of the app's services
- **THEN** it is disconnected and the user is told it is not a trainer, heart rate strap or controller

#### Scenario: Switch remembered
- **WHEN** the user turns "Show all devices" on and reopens the app
- **THEN** the switch is still on
