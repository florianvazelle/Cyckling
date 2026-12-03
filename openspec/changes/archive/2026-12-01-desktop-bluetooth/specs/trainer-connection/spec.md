# Spec Delta

## ADDED Requirements

### Requirement: Desktop Bluetooth
On Windows, macOS and Linux builds, the system SHALL scan for nearby devices advertising Fitness Machine, Cycling Power or Heart Rate services, list them by name as they are found, and connect to the device the user picks. A remembered device found during a scan SHALL be connected without the user picking it again.

#### Scenario: Scan lists trainers
- **WHEN** the user presses Connect for the trainer on a desktop build and a trainer is advertising nearby
- **THEN** the trainer appears in the found list by name, and choosing it connects it as the trainer

#### Scenario: Remembered trainer
- **WHEN** the user presses Reconnect for a trainer paired in a previous session and it is advertising
- **THEN** it connects without being picked from the list

### Requirement: No adapter on desktop
When a desktop computer has no Bluetooth adapter, or the adapter cannot be used, the system SHALL say so on the devices screen and offer the simulated trainer.

#### Scenario: Adapter missing
- **WHEN** the devices screen opens on a computer without a usable Bluetooth adapter
- **THEN** it says Bluetooth isn't available and the simulated trainer can still be used
