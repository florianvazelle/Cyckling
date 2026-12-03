# audio Specification

## Purpose

Gives riders sound they can rely on without looking at the screen (workout cues), plus music and ambient sound for long indoor sessions, with volumes they control.

## Requirements

### Requirement: Workout cues
During a workout ride, the system SHALL play a short countdown beep at 3, 2 and 1 seconds before each block change, a distinct cue when a block above 100 % FTP starts, and a completion cue when the workout ends.

#### Scenario: Countdown before an interval
- **WHEN** a workout block has 3, 2 and then 1 second left before a 110 % block
- **THEN** three countdown beeps play, followed by the effort cue when the 110 % block starts

#### Scenario: Easy block starts
- **WHEN** a 50 % recovery block starts
- **THEN** no effort cue plays

### Requirement: Music
The system SHALL play a looping menu theme on the menus and a looping riding theme during rides, both made with nota and bundled with the app. Music SHALL be lowered while a cue plays and restored after.

#### Scenario: Ducking
- **WHEN** a countdown beep plays during a ride
- **THEN** the music is quieter during the beep and back to its level afterwards

### Requirement: Free ride ambient sound
During a free ride, the system SHALL play a countryside ambient bed and wind noise whose volume rises with the rider's speed and is silent when stopped.

#### Scenario: Faster is louder
- **WHEN** the rider speeds up from 5 m/s to 12 m/s
- **THEN** the wind noise gets louder, and it is silent at 0 m/s

### Requirement: Volume settings
The system SHALL offer separate volumes for music, ambient sound and cues (0–100 %) and a mute switch, stored on the device and applied on every launch.

#### Scenario: Volumes kept
- **WHEN** the user sets music to 30 % and restarts the app
- **THEN** music is still at 30 %

#### Scenario: Mute
- **WHEN** the user turns mute on
- **THEN** no music, ambient sound or cue is heard until mute is turned off
