# Spec Delta

## Purpose

Defines the control modes the app sends to a controllable trainer (ERG, resistance level, simulation), their limits, and the rider's grade difficulty setting.

## ADDED Requirements

### Requirement: Taking control
Before the first control command, the system SHALL request control of an FTMS trainer and start it. A control command the trainer rejects SHALL be reported to the user, and the ride SHALL continue.

#### Scenario: Control rejected
- **WHEN** the trainer answers a control request with a failure result
- **THEN** the user is told the trainer refused control and live data keeps being recorded

### Requirement: ERG mode
The system SHALL set a target power on the trainer in ERG mode. When the rider starts pedalling from a standstill (cadence below 20 rpm), the sent target SHALL start at 50% and rise linearly to 100% over 6 seconds.

#### Scenario: Target power
- **WHEN** ERG is set to 225 W while the rider is pedalling
- **THEN** the trainer receives a target power of 225 W

#### Scenario: Start from standstill
- **WHEN** ERG is 200 W and the rider starts pedalling from standstill
- **THEN** the trainer receives 100 W first and 200 W after 6 seconds

### Requirement: Resistance level
The system SHALL offer resistance levels 0 to 100% when ERG and simulation are off, and send them to the trainer.

#### Scenario: Level change
- **WHEN** the user sets the level to 40%
- **THEN** the trainer receives a resistance level command for 40%

### Requirement: Simulation mode and grade difficulty
The system SHALL send grade, wind speed, rolling resistance and wind resistance in simulation mode. The grade sent SHALL be the road grade multiplied by the grade difficulty setting (0–100%, default 50%, stored on the device), then clamped to -10%..+20%.

#### Scenario: Default difficulty
- **WHEN** the road grade is 8% with the default difficulty
- **THEN** the trainer receives a grade of 4%

#### Scenario: Very steep road
- **WHEN** the road grade is 30% with difficulty 100%
- **THEN** the trainer receives a grade of 20%
