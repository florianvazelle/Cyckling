# virtual-shifting Specification

## Purpose

Makes a single-speed drivetrain such as Zwift Cog feel geared on route rides: the app keeps a virtual gear and turns gear, cadence and road into the resistance the trainer holds.

## Requirements


### Requirement: Virtual shifting setting
The devices screen SHALL offer a Virtual shifting switch, on by default, shown only while a controllable trainer (an FTMS trainer or the simulated trainer) is connected, and stored per profile under a new key so a value saved by older builds is ignored. A Zwift Cog cannot be detected over Bluetooth, so compatibility SHALL be judged from the trainer alone.

#### Scenario: Off by default
- **WHEN** no controllable trainer is connected (none, or only a power meter)
- **THEN** the devices screen shows no Virtual shifting switch and no gear is in use

#### Scenario: Turned on
- **WHEN** the rider turns the switch back on after turning it off, and starts a free ride with an FTMS trainer
- **THEN** the HUD shows a gear and the trainer receives power targets instead of a grade

#### Scenario: Saved by an older build
- **WHEN** the settings file holds `virtual_shifting: false` from an older build and an FTMS trainer is connected
- **THEN** the switch is on

### Requirement: Gear table
The system SHALL offer 24 virtual gears, with gear ratios rising progressively from 0.75 (gear 1) to 5.49 (gear 24), and SHALL start each session in gear 12. Shifting past gear 1 or gear 24 SHALL keep the gear unchanged.

#### Scenario: Top gear
- **WHEN** the rider is in gear 24 and shifts up
- **THEN** the gear stays 24

#### Scenario: Ratios
- **WHEN** the gear table is read
- **THEN** gear 1 is 0.75, gear 24 is 5.49 and every gear is higher than the one before

### Requirement: Gear to resistance
While gears are in use, the system SHALL set the trainer's ERG target to the power the road model needs at the virtual speed, where virtual speed is cadence × gear ratio × 2.105 m wheel circumference, on the road grade scaled by the grade difficulty, for the rider weight plus the chosen bike's weight. Without cadence it SHALL fall back to the grade simulation.

#### Scenario: Harder gear
- **WHEN** the rider holds 90 rpm on a flat road and shifts from gear 12 to gear 13
- **THEN** the trainer's power target rises

#### Scenario: Climbing
- **WHEN** the rider holds the same gear and cadence and the road goes from 0 % to 6 %
- **THEN** the trainer's power target rises

#### Scenario: No cadence
- **WHEN** the trainer reports no cadence
- **THEN** the trainer receives the scaled road grade as a simulation command

#### Scenario: Heavier rider
- **WHEN** two riders of 60 kg and 90 kg hold the same gear and cadence on a 6 % climb
- **THEN** the 90 kg rider's power target is higher

### Requirement: Shifting
The rider SHALL be able to shift with a paired controller's shift buttons, with the Up and Page Up (harder) and Down and Page Down (easier) keys, and with − and + gear buttons on the HUD.

#### Scenario: Keyboard shifting
- **WHEN** gears are in use and the rider presses Page Up
- **THEN** the gear goes up by one and the HUD shows it

#### Scenario: Click shifting
- **WHEN** gears are in use and the rider presses shift-up on a Zwift Click
- **THEN** the gear goes up by one

### Requirement: Gear on the HUD
Whenever gears are in use, the HUD SHALL show the current gear out of 24 with its − and + gear buttons and a bar per gear, the gear in use highlighted. The gear SHALL be hidden while gears are not in use.

#### Scenario: Gear shown
- **WHEN** a free ride or real road ride starts with a controllable trainer
- **THEN** the HUD reads "Gear 12/24"

#### Scenario: Gear follows the workout ERG switch
- **WHEN** the rider turns ERG off during a workout block
- **THEN** the HUD shows the gear in place of the workout intensity, and turning ERG back on hides it again

### Requirement: When gears are in use
Virtual gears SHALL be in use whenever the Virtual shifting switch is on, a controllable trainer (a connected FTMS trainer or the simulated trainer) is in use and ERG is off: on every free ride and real road ride, and in a workout while its ERG switch is off or during a free ride or on-feel block. They SHALL NOT be in use with a power-only source, with no trainer, while ERG is on, or while the switch is off.

#### Scenario: First free ride
- **WHEN** the app starts for the first time with an FTMS trainer connected and the rider starts a free ride
- **THEN** the HUD shows "Gear 12/24" and the trainer receives power targets from the gear

#### Scenario: Real road
- **WHEN** the rider starts a real road ride with a controllable trainer
- **THEN** gears are in use

#### Scenario: Workout with ERG on
- **WHEN** a workout block with a target runs with ERG on
- **THEN** gears are not in use and the trainer holds the block target

#### Scenario: Power meter only
- **WHEN** the trainer slot holds a power-only source
- **THEN** gears are not in use and no gear is shown

#### Scenario: Switch turned off
- **WHEN** the rider has turned Virtual shifting off and starts a free ride with an FTMS trainer
- **THEN** no gear is shown and the trainer receives the scaled road grade as a simulation command

### Requirement: Virtual shifting on the home screen
While the Virtual shifting switch is on and a controllable trainer is connected, the home screen's device pill SHALL show a cassette icon before its ›, in small and large windows alike, with "Virtual shifting" in its tooltip. With the switch off, no controllable trainer, or a power-only source, the pill SHALL NOT show it.

#### Scenario: Trainer connected
- **WHEN** an FTMS trainer is connected and the switch is on
- **THEN** the home screen's device pill shows the cassette icon, in an 800×480 window too

#### Scenario: Power meter only
- **WHEN** only a power meter is connected
- **THEN** the device pill shows no cassette icon

#### Scenario: Switch off
- **WHEN** the rider turns the switch off on the Devices screen and returns home
- **THEN** the device pill no longer shows the cassette icon
