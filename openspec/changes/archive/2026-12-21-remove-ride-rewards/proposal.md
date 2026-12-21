# Proposal

## Why

The cookie reward (1 per 5 km, a HUD note, a report line and a ride card number) is being dropped from Cyckling. The product owner decided to remove the concept entirely rather than keep a reward loop that doesn't fit the app.

## What Changes

- **BREAKING** (for riders used to it): no more "+1 cookie · n this ride" note on the HUD, no "n cookies earned" line on the ride report, and no "Cookies" number on the ride card.
- The `ride-rewards` capability is removed: its three requirements go.
- The ride card's list of numbers no longer includes cookies.
- Code, tests and the 4 translated strings that only served cookies are deleted. Saved rides are untouched, because the count was never stored, only worked out from the distance.
- The design canvas Report mockup drops its "5 cookies earned" line. README and TODO.md stop mentioning the reward.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `ride-rewards`: all requirements removed (the capability goes away when this change is archived).
- `ride-card`: "Chosen numbers" no longer offers cookies.

## Impact

- Deleted: `scripts/ride_rewards.gd` (`RideRewards`), `test_cookies` and `test_cookie_waits_for_easy` in `tests/test_sharing.gd`.
- `scenes/ride_screen.gd` (the cookie tick handler and its counter), `scenes/ride_report.gd` (the cookie line), `scenes/ride_card.gd` (the cookies number).
- `assets/i18n/strings.csv`: 4 rows removed.
- `README.md`, `TODO.md`, the "Trainer Ride HUD" canvas (`Report.dc.html`) and its generator.
