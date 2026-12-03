# Spec Delta

## ADDED Requirements

### Requirement: Android Bluetooth
On Android, the system SHALL scan for nearby devices advertising Fitness Machine, Cycling Power or Heart Rate services, list them by name, connect to the device the user picks, and exchange data with it like on the other platforms.

#### Scenario: Pairing on a tablet
- **WHEN** the user presses Connect for the trainer on Android and a trainer is advertising nearby
- **THEN** it appears in the found list, and choosing it connects it as the trainer

### Requirement: Android Bluetooth permissions
On Android, the system SHALL ask for the Bluetooth permissions it needs (nearby devices on Android 12 and later, location on older versions) before scanning. If the user refuses, it SHALL explain that Bluetooth can't be used without them and offer the simulated trainer.

#### Scenario: Permission refused
- **WHEN** the user refuses the nearby devices permission
- **THEN** the devices screen explains why Bluetooth is unavailable and the simulated trainer can still be used
