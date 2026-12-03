# Tasks

## 1. Ramp test ends on failure

- [x] 1.1 In `data/workouts.json` remove the `steps` param of `ramp-test` and make its `repeat` the literal `40`; verify `test_all_templates_expand` still passes and the expanded ramp test has 42 blocks
- [x] 1.2 Add `"template"` to `WorkoutLibrary.selected` in `scenes/workouts_screen.gd::_ride()` and copy it into `Recorder.ride.workout` in `scenes/ride_screen.gd::_on_start()`; verify by a test that a saved ride from a ramp-test variant keeps `workout.template == "ramp-test"` (or by inspecting a recorded ride JSON)
- [x] 1.3 In `scripts/workout_player.gd` add `ends_on_failure`, `FAIL_RATIO`, `FAIL_SECONDS`, `signal test_ended`, the under-target counter in `tick()` and the jump to the last block with a new lap; add tests in `tests/test_workouts.gd` for: 10 s under 80 % on a step jumps to cool-down and adds a lap, a 6 s dip does not, 0 W during warm-up does not; run `godot --headless -s tests/run_tests.gd`
- [x] 1.4 In `scenes/ride_screen.gd` set `_player.ends_on_failure` for ramp-test rides and on `test_ended` show "Ramp test over. Cool down, then press Finish." in the banner/message; add the French row to `assets/i18n/strings.csv`; verify with a simulated-trainer ramp test (effort to 0 mid-steps) and `test_every_string_has_french`

## 2. FTP estimate on the report

- [x] 2.1 Add `RideMetrics.best_average(power, seconds)` and `RideMetrics.ramp_ftp(ride)` in `scripts/ride_metrics.gd`; tests in `tests/test_recording.gd`: best minute 325 W gives 244 W, under 60 s or not a ramp test gives 0, null power counts as 0
- [x] 2.2 In `scenes/ride_report.gd` add the result card after the 4 numbers (estimate, "75 % of your best minute (%d W)", "%+d W from your current FTP (%d W)", "Use as FTP" → `Profile.set_value("ftp_w", …)`, then "FTP set to %d W"; range error into `_message`); French rows in `assets/i18n/strings.csv`; verify by opening a ramp ride report in both modes (screenshot), pressing the button and checking the profile, and `test_every_string_has_french`

## 3. FTP nudge on Home

- [x] 3.1 Add `nudge_path`, `ftp_nudge_due(saved_rides)` and `ftp_nudge_answered(saved_rides)` to `scripts/rider_profile.gd`; tests in `tests/test_profile.gd`: due at 2 rides with default FTP, not due at 1, after an answer at 2 not due at 6 and due at 7, never after 3 answers, never with FTP 250 W, state survives a reload
- [x] 3.2 In `scenes/main_menu.gd` show the nudge card under "Ride" when due (`RideHistory.list().size()`), with "Ramp test (20 min)" starting the default ramp test and "Later"; both call `ftp_nudge_answered` and remove the card; French rows; verify by a driven run with 2 saved rides (card shown, Later hides it, Ramp test opens the ride with the ramp test banner) and the layout check at the 3 window sizes

## 4. Ride report: More numbers

- [x] 4.1 In `scenes/ride_report.gd` move the details label into a `FoldableContainer` titled "More numbers", folded on open; French row; verify by screenshots of the report folded and unfolded, and the layout check reports no overlap

## 5. Integration

- [x] 5.1 Run `godot --headless -s tests/run_tests.gd` (0 failures) and a full simulated ramp test end to end: fail on a step, cool-down, Finish, report card, Use as FTP, Home no longer nudges
