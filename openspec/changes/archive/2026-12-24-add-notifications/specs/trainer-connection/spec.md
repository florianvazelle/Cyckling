# Spec Delta

## ADDED Requirements

### Requirement: Connection messages on every screen
Messages about devices SHALL be shown as notifications on whatever screen is open, not only on the devices and ride screens. A device that reconnected or a trainer that gave ERG control back SHALL be an ok notification. A device that disconnected SHALL be a warn notification. A refused device, a failed connection and a command the trainer rejected SHALL be error notifications. Quiet reconnection attempts SHALL still show nothing.

#### Scenario: Reconnected
- **WHEN** the trainer reconnects by itself while the rider is on the workouts screen
- **THEN** "<trainer> reconnected." is shown as an ok notification on the workouts screen

#### Scenario: Disconnected
- **WHEN** the heart rate strap drops during a ride
- **THEN** "<strap> disconnected." is shown as a warn notification

#### Scenario: Not a trainer
- **WHEN** the rider picks a device that exposes none of the app's services
- **THEN** the message saying what it is not is shown as an error notification
