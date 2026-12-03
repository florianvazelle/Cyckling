# Spec Delta

## ADDED Requirements

### Requirement: Android file delivery
On Android, the system SHALL save an exported activity file to the device's Downloads folder under its export name and tell the user where it was saved. If saving fails, the user SHALL see an error and the ride SHALL stay in the history.

#### Scenario: Export on Android
- **WHEN** the user exports a ride as FIT on Android
- **THEN** `ride-YYYY-MM-DD-HHMM.fit` is saved in Downloads and the user is told so
