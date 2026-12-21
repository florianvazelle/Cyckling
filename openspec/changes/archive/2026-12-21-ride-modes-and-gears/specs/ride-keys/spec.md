## MODIFIED Requirements

### Requirement: Harder and easier keys
During a ride, Up and Page Up SHALL be the "harder" key and Down and Page Down the "easier" key, each doing the same thing: shift one gear while gears are in use; otherwise change the simulated rider's cadence by 5 rpm with the simulated trainer; otherwise act as the HUD's trainer-side + and − (the workout intensity). A handlebar controller's + and − SHALL follow the same rule. Holding a key SHALL repeat it.

#### Scenario: Page-turner in an ERG ride
- **WHEN** the rider presses Page Down on a remote during a workout with ERG on, at intensity 0 %
- **THEN** the intensity becomes -5 %, exactly as pressing Down does

#### Scenario: Route ride with virtual shifting
- **WHEN** a real road ride runs on a controllable trainer, so gears are in use, and the rider presses Up
- **THEN** the gear goes up by one, exactly as pressing Page Up does

#### Scenario: Keys work with a button focused
- **WHEN** the rider has just clicked a HUD button and presses Down
- **THEN** the ride action runs and focus does not move between buttons

#### Scenario: Controller matches the keys
- **WHEN** a workout runs on the simulated trainer with ERG on and the rider presses + on a controller
- **THEN** the simulated cadence rises by 5 rpm, exactly as pressing Up does
