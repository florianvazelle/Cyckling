# Tasks

## 1. Remove cookies from the app

- [x] 1.1 Delete `scripts/ride_rewards.gd` (and its `.uid`). Remove the cookie counter, its restore on recovery and the `Recorder.ticked` handler from `scenes/ride_screen.gd`; the cookie line from `scenes/ride_report.gd`; the `cookies` number from `scenes/ride_card.gd`. Verify: `grep -rni cookie scripts scenes` finds nothing.
- [x] 1.2 Remove the 4 cookie rows from `assets/i18n/strings.csv`. Verify: `grep -i "cookie\|biscuit" assets/i18n/strings.csv` finds nothing.
- [x] 1.3 In `tests/test_sharing.gd`, delete `test_cookies` and `test_cookie_waits_for_easy`, and assert "cookies" is not in `RideCard.numbers` for a 6 km ride. Run `godot --headless --import`, then `just test`. Verify: no `FAIL|failure` and no "not declared" errors.

## 2. Docs and design

- [x] 2.1 Drop the reward line from `README.md`; in `TODO.md` mark the Tour du Pain reward item as removed. Verify: `grep -i "cookie\|reward" README.md` finds nothing.
- [x] 2.2 Remove "5 cookies earned" from the Report artboard in the design canvas generator and on the canvas. Verify: the live `Report.dc.html` has no "cookie".
