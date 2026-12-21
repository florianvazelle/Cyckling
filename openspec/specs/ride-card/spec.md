# ride-card Specification

## Purpose

Turns a ride into a picture the rider can share wherever they like, made on the device with no upload or account.

## Requirements

### Requirement: Share from the report
The ride report SHALL offer a secondary "Share" action that opens a card with a preview of the ride card image, chips for the numbers to show, chips for the look, and a primary "Save image" button.

#### Scenario: Opening the card
- **WHEN** the rider presses Share on a ride report
- **THEN** a card shows the preview with the ride's title, date and its 4 big numbers selected

### Requirement: Chosen numbers
The rider SHALL be able to choose up to 4 numbers among distance, moving time, average power, training load, normalized power, average heart rate, average cadence and max power. Choosing a 5th number SHALL be refused while 4 are chosen. Numbers the ride lacks SHALL not be offered.

#### Scenario: Fifth number
- **WHEN** 4 numbers are chosen and the rider taps a fifth
- **THEN** it stays unselected and the preview keeps 4 numbers

#### Scenario: No heart rate
- **WHEN** a ride has no heart rate
- **THEN** average heart rate is not offered

#### Scenario: No cookies
- **WHEN** the rider opens the card for a 30 km ride
- **THEN** no "Cookies" number is offered

### Requirement: Card looks
The card SHALL offer 3 looks: Dark (the app's warm dark panel with the accent colour), Light (light background, dark text) and Chart (dark with the ride's power chart behind the numbers). The preview SHALL show the chosen look.

#### Scenario: Switching look
- **WHEN** the rider picks Light
- **THEN** the preview turns light and the saved image matches it

### Requirement: Saving the image
"Save image" SHALL make a 1080×1080 PNG of the card, named like the activity exports with a .png extension, and deliver it the way exports are delivered on each platform (download on the web, Downloads on Android, a save dialog on desktop), with no network use.

#### Scenario: Web
- **WHEN** the rider presses Save image in the web app
- **THEN** a file like "ride-2026-12-01-0715.png" of 1080×1080 pixels is downloaded
