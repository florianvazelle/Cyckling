# supported-trainers Specification

## Purpose

Tells riders, offline and before pairing, which trainer models work with the app and how well, with a short note per model.

## Requirements

### Requirement: Trainer list
The system SHALL ship a list of trainer models, each with a brand, a model name, one status among Tested, Should work, Power only and Not supported, and a note. The devices screen SHALL open it, and it SHALL show the models grouped by brand, brands and models in alphabetical order. "Tested" SHALL only be used for models confirmed on real hardware.

#### Scenario: Grouped by brand
- **WHEN** the user opens the supported trainers list from the devices screen
- **THEN** models appear under their brand name, in alphabetical order

### Requirement: Trainer list search and filters
The list SHALL offer a search over brand and model names and one filter chip per status labelled with the number of models matching the search in that status. Choosing a chip SHALL show only that status; choosing it again SHALL show all. When nothing matches, the list SHALL say so.

#### Scenario: Search
- **WHEN** the user types "kickr"
- **THEN** only models whose brand or name contains "kickr", ignoring case, are shown, and the chip counts reflect those models

#### Scenario: Status chip
- **WHEN** the user picks "Power only (3)"
- **THEN** exactly the 3 power-only models matching the search are shown

#### Scenario: No match
- **WHEN** the search matches no model
- **THEN** the list reads "No trainer matches. If yours has Bluetooth FTMS, it should work."

### Requirement: Model note
Each model row SHALL show its name and status, and tapping it SHALL expand or collapse its note.

#### Scenario: Expand a note
- **WHEN** the user taps a model row
- **THEN** its note appears under it, and tapping again hides it
