# ride-rewards Specification

## Purpose

Gives every ride something small and countable to look forward to, without accounts, scores or online leaderboards.

## Requirements

### Requirement: Cookies per distance
A ride SHALL earn 1 cookie for each full 5 km ridden. The count SHALL be worked out from the ride's distance, so recovered and saved rides show the same count.

#### Scenario: 23 km ride
- **WHEN** a ride covers 23.4 km
- **THEN** it has earned 4 cookies

### Requirement: Held back during hard efforts
When a cookie is earned, the HUD SHALL show a short note like "+1 cookie · 3 this ride" for a few seconds. While the last 10 seconds average above 105 % of FTP, the note SHALL wait and be shown once the effort eases.

#### Scenario: Earned during a sprint
- **WHEN** the rider passes 10 km while averaging 130 % of FTP
- **THEN** no note shows until the 10-second average drops to 105 % of FTP or less, and then "+1 cookie · 2 this ride" shows

### Requirement: Cookies on the report
The ride report SHALL show the ride's cookie count in one line under the big numbers when it is at least 1.

#### Scenario: Report
- **WHEN** a 12 km ride is finished
- **THEN** the report reads "2 cookies earned"

#### Scenario: Short ride
- **WHEN** a 3 km ride is finished
- **THEN** no cookie line is shown
