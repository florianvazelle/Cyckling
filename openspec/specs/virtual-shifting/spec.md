# virtual-shifting Specification

## Purpose

Makes a single-speed drivetrain such as Zwift Cog feel geared on route rides: the app keeps a virtual gear and turns gear, cadence and road into the resistance the trainer holds.

## Requirements

### Requirement: Virtual shifting setting
The devices screen SHALL offer a virtual shifting switch, off by default and stored on the device. Virtual shifting SHALL be in use only when the switch is on, a controllable trainer is connected and the trainer is in simulation mode (a route ride).

#### Scenario: Off by default
- **WHEN** the app starts for the first time and the rider starts a route ride
- **THEN** the trainer receives the road grade as before and no gear is shown

#### Scenario: Turned on
- **WHEN** the rider turns virtual shifting on and starts a route ride
- **THEN** the HUD shows a gear and the trainer receives power targets instead of a grade

### Requirement: Gear table
The system SHALL offer 24 virtual gears, with gear ratios rising progressively from 0.75 (gear 1) to 5.49 (gear 24), and SHALL start each session in gear 12. Shifting past gear 1 or gear 24 SHALL keep the gear unchanged.

#### Scenario: Top gear
- **WHEN** the rider is in gear 24 and shifts up
- **THEN** the gear stays 24

#### Scenario: Ratios
- **WHEN** the gear table is read
- **THEN** gear 1 is 0.75, gear 24 is 5.49 and every gear is higher than the one before

### Requirement: Gear to resistance
While virtual shifting is in use, the system SHALL set the trainer's ERG target to the power the road model needs at the virtual speed, where virtual speed is cadence × gear ratio × 2.105 m wheel circumference, on the road grade scaled by the grade difficulty, for the rider plus bike mass. Without cadence it SHALL fall back to the grade simulation.

#### Scenario: Harder gear
- **WHEN** the rider holds 90 rpm on a flat road and shifts from gear 12 to gear 13
- **THEN** the trainer's power target rises

#### Scenario: Climbing
- **WHEN** the rider holds the same gear and cadence and the road goes from 0 % to 6 %
- **THEN** the trainer's power target rises

#### Scenario: No cadence
- **WHEN** the trainer reports no cadence
- **THEN** the trainer receives the scaled road grade as without virtual shifting

### Requirement: Shifting
The rider SHALL be able to shift with a paired controller's shift buttons, with the Page Up (harder) and Page Down (easier) keys, and with − and + gear buttons on the HUD.

#### Scenario: Keyboard shifting
- **WHEN** virtual shifting is in use and the rider presses Page Up
- **THEN** the gear goes up by one and the HUD shows it

### Requirement: Gear on the HUD
While virtual shifting is in use, the HUD SHALL show the current gear out of 24 with its − and + gear buttons.

#### Scenario: Gear shown
- **WHEN** a route ride with virtual shifting starts
- **THEN** the HUD reads "Gear 12/24"
