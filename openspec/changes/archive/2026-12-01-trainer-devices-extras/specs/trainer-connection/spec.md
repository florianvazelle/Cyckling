# Spec Delta

## MODIFIED Requirements

### Requirement: Device cards
The devices screen SHALL show each device as a card with its name, a status line coloured by state, what it supports (for example "ERG and simulation supported" or "Power only"), and its main action (Connect, Reconnect or Disconnect). It SHALL show a hint to wake the device before scanning, and a banner when the trainer is connected and ready. While a scan lists devices, the found list SHALL be shown even when empty and SHALL read "Wake it by turning the pedals, then pick it from the list."

#### Scenario: Ready banner
- **WHEN** a controllable trainer connects
- **THEN** its card reads "Connected" with "ERG and simulation supported", and a banner says the trainer is ready

#### Scenario: Wake hint while scanning
- **WHEN** the user presses Connect on a desktop or Android build and no device has been found yet
- **THEN** the found list is shown with "Wake it by turning the pedals, then pick it from the list."

## ADDED Requirements

### Requirement: Show all devices
The devices screen SHALL offer a "Show all devices" switch, saved on the device. When it is on, the trainer scan SHALL list every named nearby device, not only those advertising Fitness Machine or Cycling Power. A picked device that turns out to expose neither service SHALL still be refused with the existing message.

#### Scenario: Trainer that hides its services
- **WHEN** "Show all devices" is on and a trainer advertises only its name
- **THEN** it appears in the found list, and choosing it connects it as the trainer once its services are read

#### Scenario: Not a trainer
- **WHEN** "Show all devices" is on and the user picks a device with neither Fitness Machine nor Cycling Power
- **THEN** it is disconnected and the user is told it is not a trainer or power meter

#### Scenario: Switch remembered
- **WHEN** the user turns "Show all devices" on and reopens the app
- **THEN** the switch is still on

### Requirement: Trainer held by another app
When another app holds control of the connected trainer, the trainer card SHALL say "Another app holds the trainer. You ride on its power; ERG comes back when it lets go." The trainer SHALL keep counting as connected and its live data SHALL keep being recorded.

#### Scenario: Card while held
- **WHEN** a connected trainer refuses control
- **THEN** its card shows the held message instead of the ready banner, and power keeps reaching the ride
