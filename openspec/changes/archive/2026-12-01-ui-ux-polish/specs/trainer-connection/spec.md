# Spec Delta

## ADDED Requirements

### Requirement: Device cards
The devices screen SHALL show each device as a card with its name, a status line coloured by state, what it supports (for example "ERG and simulation supported" or "Power only"), and its main action (Connect, Reconnect or Disconnect). It SHALL show a hint to wake the device before scanning, and a banner when the trainer is connected and ready.

#### Scenario: Ready banner
- **WHEN** a controllable trainer connects
- **THEN** its card reads "Connected" with "ERG and simulation supported", and a banner says the trainer is ready
