# Spec Delta

## MODIFIED Requirements

### Requirement: Simulated trainer
The system SHALL offer a simulated trainer with the same capabilities as a controllable trainer, driven by the keyboard (the harder and easier keys, Up/Page Up and Down/Page Down, change rider effort by 10 W, except that they shift gears while virtual shifting is in use) and by the HUD's effort − and + buttons. In ERG mode it SHALL report the target power.

#### Scenario: Riding without hardware
- **WHEN** the user selects the simulated trainer and presses Up 20 times
- **THEN** live power is 200 W and a ride can be recorded

#### Scenario: Page-turner on the simulated trainer
- **WHEN** the user rides the simulated trainer without virtual shifting and presses Page Up 5 times
- **THEN** the rider's effort rises by 50 W
