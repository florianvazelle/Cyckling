# Spec Delta

## ADDED Requirements

### Requirement: Power spike filter
The system SHALL ignore any power reading above 3000 W and keep the previous power value instead.

#### Scenario: Glitchy power meter
- **GIVEN** the power meter reports 240 W
- **WHEN** its next reading is 65 000 W
- **THEN** live power stays 240 W and no sample above 3000 W is recorded

### Requirement: Quiet source detection
When a connected trainer or power meter that has already sent data sends nothing for 3 seconds, the system SHALL treat its power, cadence and speed as absent until it sends again, instead of reusing its last values.

#### Scenario: Power meter stops sending
- **GIVEN** a power meter reporting 200 W
- **WHEN** it sends no notification for 3 s while still connected
- **THEN** live power and cadence are absent and the ride auto-pauses

### Requirement: Calm reconnection
After an unexpected disconnection, the system SHALL try to reconnect the same device by itself, one attempt at a time, waiting 2, 4, 8 and 16 seconds between attempts and then 30 seconds, without a message per failed attempt. It SHALL stop when the device is back, or when the user disconnects it or picks another device.

#### Scenario: Trainer sleeps and wakes
- **GIVEN** the trainer dropped and stays asleep for 2 minutes
- **WHEN** it wakes up
- **THEN** it is reconnected within 30 s, its mode and target are sent again, and the user is told it reconnected

#### Scenario: No hammering
- **WHEN** the trainer stays off for 10 minutes
- **THEN** no more than 25 connection attempts were made and no error message was shown for them

#### Scenario: User disconnects
- **WHEN** the user disconnects a device that is waiting to reconnect
- **THEN** no further attempt is made

## MODIFIED Requirements

### Requirement: Connection state and last device
The system SHALL show each device's state (disconnected, connecting, connected) and kind (controllable or power only), SHALL report an unexpected disconnection during a ride without finishing the ride (the ride auto-pauses until data returns), and SHALL remember the last paired device names on the device.

#### Scenario: Trainer drops during a ride
- **WHEN** the trainer disconnects while a ride is recording
- **THEN** the ride is not finished, power becomes absent, the user is told the trainer disconnected, and the ride auto-pauses after 3 s

#### Scenario: Last device remembered
- **WHEN** the devices screen opens after a trainer was paired in a previous session
- **THEN** that trainer's name is shown with a Reconnect action
