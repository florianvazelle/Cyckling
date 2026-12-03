# app-language Specification

## Purpose

Lets riders use the app in English or French, chosen automatically from the device language or set by the rider, and defines which text is translated.

## Requirements

### Requirement: Supported languages
The system SHALL offer English and French. English SHALL be the fallback for any text without a French translation and for any device language other than French.

#### Scenario: Device in German
- **GIVEN** the language setting is automatic
- **WHEN** the app starts on a device whose language is German
- **THEN** every screen is in English

### Requirement: Automatic language from the device
When the language setting is automatic, the system SHALL show French if the device or browser language is French (any region) and English otherwise.

#### Scenario: Device in French
- **GIVEN** the language setting is automatic
- **WHEN** the app starts on a device whose language is French (Canada)
- **THEN** the main menu, profile, workouts, routes, history, devices, ride and ride report screens are in French

### Requirement: Rider language override
The profile screen SHALL offer a language choice of Automatic, English or Français. A new choice SHALL apply right away without restarting the app and SHALL be kept after a restart.

#### Scenario: Switching to French
- **GIVEN** the app is in English
- **WHEN** the rider picks Français on the profile screen
- **THEN** the profile screen and every screen opened afterwards are in French

#### Scenario: Choice survives restart
- **GIVEN** the rider picked English on a French device
- **WHEN** the app is closed and opened again
- **THEN** the app is in English

### Requirement: Translated interface text
In French, the system SHALL translate all text shown to the rider: screen titles, buttons, labels, the ride HUD, workout banners and power zone words, the ride report including weekday and month names, dialogs, and validation, connection and save messages.

#### Scenario: French ride report date
- **GIVEN** the app is in French
- **WHEN** the rider opens a ride started on Monday 3 March 2025 at 07:05
- **THEN** the date reads "lundi 3 mars 2025, 07:05"

#### Scenario: French validation message
- **GIVEN** the app is in French
- **WHEN** the rider enters an FTP of 900 W
- **THEN** the refusal message is in French and states the allowed range 50 to 600 W

### Requirement: Translated workout library
In French, the system SHALL show the bundled workouts' names, goals and parameter labels in French. Filtering by goal SHALL return the same workouts in both languages, and name search SHALL match the name shown on screen. Names the rider gave to saved variants SHALL be shown as typed.

#### Scenario: Goal filter in French
- **GIVEN** the app is in French
- **WHEN** the rider selects the Endurance goal chip (shown in French)
- **THEN** the list shows the same workouts as the Endurance filter in English

#### Scenario: Variant name kept
- **GIVEN** the rider saved a variant named "Tuesday club"
- **WHEN** the app is in French
- **THEN** the variant is listed as "Tuesday club"

### Requirement: Untranslated content
The system SHALL NOT translate route names, exported activity files and their file names, or numbers' formatting. Exported FIT and GPX files SHALL be identical whatever the language.

#### Scenario: Export in French
- **GIVEN** the app is in French
- **WHEN** the rider saves a ride as FIT and GPX
- **THEN** the files and their names are the same as when the app is in English

### Requirement: Readable French text
French text SHALL use only characters available in the bundled font and SHALL fit every screen at 800×480 without overlapping controls, as the English text does.

#### Scenario: Accented characters
- **WHEN** a French screen shows text with é, è, à, ç or œ
- **THEN** every character is drawn, with no empty boxes, in desktop and web builds
