# Proposal

## Why

The ramp test is just a 25-step workout today: it stops after a fixed number of steps, says nothing about FTP, and the rider has to work out a number and type it into the profile. Many riders also keep the default 200 W FTP for ever, so every workout target and zone is wrong. The ride report from the archived ui-ux-polish change is almost complete; only the collapsed "More numbers" is missing.

## What Changes

- The ramp test ends when the rider can no longer hold the step (power stays well under the step target for a few seconds), not after a fixed number of steps; the player then goes straight to the cool-down. The "Maximum steps" parameter goes away.
- The report of a ramp test ride shows an FTP result card: the estimate (75 % of the best minute), how it was worked out, the difference from the current FTP, and an optional "Use as FTP" button that writes it to the profile.
- Home shows an FTP nudge ("Your FTP is still the default") once 2 rides are saved and the FTP is still the default, with "Ramp test (20 min)" and "Later". Later asks again after 5 more saved rides, and the nudge shows 3 times at most.
- Ride report: the secondary numbers line (NP, IF, max power, cadence, heart rate, elapsed) moves into a "More numbers" section collapsed by default.

Out of scope: auto-pause (sibling change ride-start-and-recovery), other FTP tests (20 min, 8 min), a reward loop or share card on the report.

## Capabilities

### New Capabilities
- `ftp-test`: the ramp test's end condition, the FTP estimate with "Use as FTP", and the Home nudge while the FTP is still the default.

### Modified Capabilities
- `ride-report`: Report content adds a "More numbers" section collapsed by default.

## Impact

- `data/workouts.json` (ramp-test template), `scripts/workout_player.gd`, `scripts/ride_metrics.gd`, `scripts/rider_profile.gd`
- `scenes/workouts_screen.gd` (template id on the selected workout), `scenes/ride_screen.gd`, `scenes/ride_report.gd`, `scenes/main_menu.gd`
- `assets/i18n/strings.csv` (French rows), `tests/test_workouts.gd`, `tests/test_recording.gd`, `tests/test_profile.gd`
- New file `user://ftp_nudge.json`; no change to saved rides or the profile file format.
