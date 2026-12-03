# trainer-control Specification

## Purpose

Defines the control modes the app sends to a controllable trainer (ERG, resistance level, simulation), their limits, and the rider's grade difficulty setting.

## Requirements

### Requirement: Taking control
Before the first control command, the system SHALL request control of an FTMS trainer and start it. When the trainer refuses control or reports that control was lost, the system SHALL treat it as held by another app: keep recording live data, keep only the latest wanted command, ask for control again every 10 seconds, and on success start the trainer, send that command and tell the user control is back. Any other rejected command SHALL be reported to the user, and the ride SHALL continue.

#### Scenario: Control rejected
- **WHEN** the trainer answers a control request with a failure result
- **THEN** the user is told another app holds the trainer and live data keeps being recorded

#### Scenario: Other app lets go
- **WHEN** control was refused, ERG is set to 200 W, and 10 seconds later the trainer grants control
- **THEN** the trainer receives start and a target power of 200 W, and the user is told ERG is back

#### Scenario: Control lost during a ride
- **WHEN** the trainer's status reports control permission lost
- **THEN** the trainer is shown as held by another app and control is requested again 10 seconds later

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
The system SHALL send grade, wind speed, rolling resistance and wind resistance in simulation mode. The grade sent SHALL be the road grade multiplied by the grade difficulty setting (0–100%, default 50%) and, when a trainer mass is set (40–150 kg, default unset), by the rider plus bike weight divided by that mass, then clamped to -10% and the max grade setting (5–20%, default 20%). All three settings SHALL be stored on the device.

#### Scenario: Default difficulty
- **WHEN** the road grade is 8% with the default difficulty and no trainer mass set
- **THEN** the trainer receives a grade of 4%

#### Scenario: Very steep road
- **WHEN** the road grade is 30% with difficulty 100% and the default max grade
- **THEN** the trainer receives a grade of 20%

#### Scenario: Heavier rider than the trainer assumes
- **WHEN** the road grade is 6% with difficulty 100%, the rider plus bike weigh 90 kg and the trainer mass is 75 kg
- **THEN** the trainer receives a grade of 7.2%

#### Scenario: Lower max grade
- **WHEN** the max grade is 12% and the road grade is 18% with difficulty 100% and no trainer mass set
- **THEN** the trainer receives a grade of 12%

### Requirement: Spin-down calibration
For a connected controllable trainer, the trainer details SHALL offer Calibrate, which asks the trainer for a spin-down. The system SHALL tell the rider the speed to reach, then to stop pedalling, then whether calibration succeeded or failed, from the trainer's replies. A trainer that does not support it SHALL be reported as such, and control modes SHALL resume afterwards.

#### Scenario: Successful spin-down
- **WHEN** the user presses Calibrate and the trainer accepts with a target of 32–36 km/h, then reports stop pedalling, then success
- **THEN** the user sees "Speed up to 32–36 km/h", then "Stop pedalling", then "Calibration done"

#### Scenario: Trainer without spin-down
- **WHEN** the user presses Calibrate and the trainer answers that the operation is not supported
- **THEN** the user is told this trainer can't be calibrated from the app and to use its maker's app

#### Scenario: Not offered without a trainer
- **WHEN** the trainer slot holds a power meter, the simulated trainer, or nothing
- **THEN** Calibrate is not shown
