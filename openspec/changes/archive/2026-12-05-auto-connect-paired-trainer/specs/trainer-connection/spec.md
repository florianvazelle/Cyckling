# Spec Delta

## ADDED Requirements

### Requirement: Auto-connect at app start
When the app starts on a platform that does not need the rider to pick each device (desktop and Android), the system SHALL try to connect every remembered device (trainer, heart rate strap, ride controller) without any user action, whether or not it is paired in the system's Bluetooth settings. Failed attempts SHALL be retried quietly with the calm reconnection delays, and SHALL stop for a slot once the rider disconnects it or picks the simulated trainer.

#### Scenario: Paired trainer at start
- **WHEN** the app starts with a remembered trainer that is paired, and held connected, in the system's Bluetooth settings
- **THEN** the trainer connects without the rider opening the devices screen or removing it from the system

#### Scenario: Trainer switched on later
- **WHEN** the app starts while the remembered trainer is off, and it is switched on a minute later
- **THEN** it connects at a later quiet attempt and no message is shown for the failed attempts

#### Scenario: Simulated trainer chosen
- **WHEN** the rider picks the simulated trainer while the remembered trainer is still being tried
- **THEN** no further attempt is made for the trainer

### Requirement: Paired devices found by a scan
On desktop builds, a scan SHALL also list matching devices that the system already holds connected, even though they no longer advertise.

#### Scenario: Reconnect a paired trainer
- **WHEN** the rider presses Reconnect for a remembered trainer that the system holds connected
- **THEN** it is found and connects without being removed from the system first
