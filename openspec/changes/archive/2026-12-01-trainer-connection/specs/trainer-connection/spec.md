# Spec Delta

## Purpose

Discovers, pairs and keeps connections to smart trainers, power meters and heart rate straps (or a simulated trainer), and turns what they send into live ride data.

## ADDED Requirements

### Requirement: Supported device profiles
The system SHALL connect to devices exposing Fitness Machine (FTMS), Cycling Power or Heart Rate Bluetooth services. A device with FTMS SHALL be used as a controllable trainer, a device with only Cycling Power as a power-only source, and a Heart Rate device as the heart rate source.

#### Scenario: FTMS trainer
- **WHEN** the user pairs a device that exposes FTMS
- **THEN** it is shown as a controllable trainer and its power, cadence and speed become live values

#### Scenario: Power meter only
- **WHEN** the user pairs a device that exposes only Cycling Power
- **THEN** it is shown as power only, and ERG, level and simulation controls are unavailable

### Requirement: Live data decoding
The system SHALL decode FTMS Indoor Bike Data (speed, cadence, power, heart rate when present), Cycling Power Measurement (power, cadence from crank revolutions) and Heart Rate Measurement (8- and 16-bit formats), and SHALL push the latest values to the ride recorder.

#### Scenario: FTMS notification
- **WHEN** an Indoor Bike Data notification reports 32.40 km/h, 90 rpm and 250 W
- **THEN** the live values are 9.0 m/s, 90 rpm and 250 W

#### Scenario: Cadence from crank revolutions
- **WHEN** two Cycling Power notifications report 2 more crank revolutions over 1.333 s
- **THEN** cadence is 90 rpm

#### Scenario: Speed for a power-only source
- **WHEN** the source reports power but no speed
- **THEN** speed is computed from power and the rider plus bike weight on a flat road

### Requirement: Simulated trainer
The system SHALL offer a simulated trainer with the same capabilities as a controllable trainer, driven by the keyboard (Up/Down change rider effort by 10 W). In ERG mode it SHALL report the target power.

#### Scenario: Riding without hardware
- **WHEN** the user selects the simulated trainer and presses Up 20 times
- **THEN** live power is 200 W and a ride can be recorded

### Requirement: Bluetooth availability
The system SHALL detect when the platform has no Bluetooth access (for example Firefox or Safari on the web) and SHALL say so and offer the simulated trainer instead of failing silently.

#### Scenario: Browser without Web Bluetooth
- **WHEN** the devices screen opens in a browser without Web Bluetooth
- **THEN** it explains that Chrome or Edge is needed and offers the simulated trainer

### Requirement: Connection state and last device
The system SHALL show each device's state (disconnected, connecting, connected) and kind (controllable or power only), SHALL report an unexpected disconnection during a ride without stopping the recording, and SHALL remember the last paired device names on the device.

#### Scenario: Trainer drops during a ride
- **WHEN** the trainer disconnects while a ride is recording
- **THEN** the recording continues, power becomes absent, and the user is told the trainer disconnected

#### Scenario: Last device remembered
- **WHEN** the devices screen opens after a trainer was paired in a previous session
- **THEN** that trainer's name is shown with a Reconnect action
