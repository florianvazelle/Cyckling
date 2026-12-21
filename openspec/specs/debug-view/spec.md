# debug-view Specification

## Purpose
An in-ride panel, shown and hidden with F3 in every build, that tells the rider or a tester whether virtual shifting is in use (and why not) and what was last sent to the trainer.

## Requirements

### Requirement: Debug view
The ride screen SHALL have a debug view: a HUD panel that is hidden at the start of every ride and that the F3 key shows and hides. It SHALL be available in debug and release builds alike. The Keys card SHALL list F3. The panel SHALL NOT take mouse or touch input.

#### Scenario: Hidden by default
- **WHEN** a ride starts
- **THEN** the debug view is not shown

#### Scenario: F3 toggles it
- **WHEN** the rider presses F3, then F3 again
- **THEN** the debug view appears, then hides

#### Scenario: Release build
- **WHEN** the rider presses F3 in a release build
- **THEN** the debug view appears

#### Scenario: Keys card
- **WHEN** the rider opens the Keys card
- **THEN** it lists F3 for the debug view

### Requirement: Debug view contents
The debug view SHALL show whether virtual shifting is on and, when it is off, why (no controllable trainer, ERG on, or the switch off); while gears are in use, the gear and its power target; and the last resistance command sent to the trainer, its control mode and the road grade. It SHALL replace the panel that only debug builds showed.

#### Scenario: Gears in use
- **WHEN** the rider rides a free ride in gear 12 on an FTMS trainer with the debug view shown
- **THEN** it reads that virtual shifting is on, gear 12/24 with its watts target, and the last command sent

#### Scenario: ERG on
- **WHEN** a workout block runs with ERG on and the debug view is shown
- **THEN** it reads that virtual shifting is off because ERG is on, and the last ERG target sent

#### Scenario: No trainer
- **WHEN** only a power meter is connected and the debug view is shown
- **THEN** it reads that virtual shifting is off because no controllable trainer is connected
