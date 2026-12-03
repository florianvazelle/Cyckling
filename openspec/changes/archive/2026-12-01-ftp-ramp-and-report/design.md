# Design

## Context

- The ramp test is the `ramp-test` template in `data/workouts.json`: 5 min warm-up at 45 %, `steps` (default 25) one-minute steps from `start_pct` by `increment`, 5 min cool-down. `WorkoutPlayer` (`scripts/workout_player.gd`) runs it like any workout, one tick per recorded second.
- The ride only knows the workout by name: `WorkoutLibrary.selected` and `Recorder.ride.workout` hold `{name, segments, start}`; nothing says "this is the ramp test".
- The report (`scenes/ride_report.gd`) already has title, date, note, 4 numbers, chart with target, laps with Best, zones and per-mode actions (archived ui-ux-polish, main spec `ride-report`). The secondary numbers are an always-visible muted label. Gap: "More numbers" collapsed, plus the new ramp result card.
- Home (`scenes/main_menu.gd`) is one floating card; `RideHistory.list()` gives the saved ride count; `Profile` (`RiderProfile` autoload) holds `ftp_w` with `DEFAULTS.ftp_w = 200`.

## Goals / Non-Goals

**Goals:** smallest code that ends the ramp on failure, shows a usable FTP estimate, nudges riders on the default FTP, and collapses the extra numbers.

**Non-Goals:** other FTP protocols, FTP history, changing past rides' FTP, auto-pause (sibling change `ride-start-and-recovery`), fixing the report target line after a workout is extended or cut short.

## Decisions

1. **Tag the workout with its template id.** `workouts_screen.gd::_ride()` adds `"template": _entry.template` to `WorkoutLibrary.selected`; `ride_screen.gd::_on_start()` copies it into `Recorder.ride.workout`. A ride is a ramp test when `ride.workout.get("template") == "ramp-test"`. Saved variants of the ramp test keep `template: "ramp-test"`, so they count. Old rides have no `template` and simply get no card. Alternative (match on the name "Ramp Test") rejected: names are translated and variants are renamed.
2. **Failure check in `WorkoutPlayer`.** New `var ends_on_failure := false`, `signal test_ended`, and an under-target counter. In `tick()`, while on a step (not the first or last block), take the last recorded power (`recorder.ride.samples.power.back()`, null as 0); if it is under 80 % of `current_target()` the counter goes up, else resets. At 10 it jumps to the last block (set `elapsed = block_start(last)`, `index = last`, `recorder.lap()`, `block_changed`, `_apply()`) and emits `test_ended`. Thresholds are constants (`FAIL_RATIO := 0.8`, `FAIL_SECONDS := 10`). Counting recorded seconds means a paused ride never fails. Alternative (cadence-based, like some apps) rejected: power-only setups and ERG make power the honest signal, and cadence may be absent.
3. **No step count.** The template's `steps` param is removed and `repeat` becomes the literal `40`, which no rider reaches (50 % + 39 × 6 % = 284 % FTP). Stored variants that still carry `steps` are fine: `clamp_params` only reads declared params.
4. **Estimate in `RideMetrics`.** `static func best_average(power: Array, seconds: int) -> Variant` (rolling window, null as 0, null when shorter than the window) and `static func ramp_ftp(ride) -> int` (0 when not a ramp test or under 60 s) = `roundi(0.75 * best_minute)`. Pure functions, unit-tested.
5. **Result card in the report** after the 4 numbers: "Estimated FTP N W" (title), "75 % of your best minute (M W)", "+D W from your current FTP (C W)" against `Profile.data.ftp_w` at view time, and "Use as FTP" calling `Profile.set_value("ftp_w", n)`; on "" the button is replaced by a status "FTP set to N W", otherwise the range message goes to the existing `_message`. Shown in both report modes. "Use as FTP" uses `UI.button`, not the accent: the screen's primary stays Save/Close (lesson 1 allows one accent per screen; Save matters more).
6. **Nudge state** lives in its own small file `user://ftp_nudge.json` `{answers, next_at}` (default `{0, 2}`), handled by two methods on `RiderProfile`: `ftp_nudge_due(saved_rides) -> bool` (FTP == default, answers < 3, saved_rides >= next_at) and `ftp_nudge_answered(saved_rides)` (answers + 1, next_at = saved_rides + 5). A `nudge_path` var lets tests use a temp file. Both buttons count as an answer, so a rider who starts and abandons the test is not asked at every launch. Alternative (keys inside `profile.json`) rejected: `load_profile` validates every key through `set_value`, and the nudge is not profile data.
7. **Nudge UI**: a card inside the Home menu under "Ride": the title line, then "Ramp test (20 min)" and "Later" as normal buttons. "Ramp test" sets `WorkoutLibrary.selected` from `WorkoutLibrary.template("ramp-test")` with default params and goes to `free_ride`, as the workouts screen does. The card is removed after an answer.
8. **More numbers** uses Godot's `FoldableContainer` (4.5+), folded on open, holding the existing details label. No new widget.

## Risks / Trade-offs

- [ERG holds power while the rider keeps pedalling, so failure shows as a cadence collapse and power drop a few seconds late] → 10 s at < 80 % is short enough; the best minute is unaffected by the tail.
- [With auto-pause from the sibling change, a rider who stops dead is paused rather than failed] → the rider presses Finish; the estimate still comes from the best minute. Noted for whoever applies second.
- [The report target line uses the planned segments, so after an early end it shows steps during the cool-down] → accepted; same existing limit as Extend/Skip.
- [Counting all saved rides, not only rides ridden at the default FTP] → while FTP is still the default every saved ride was ridden at it, except rides saved before a rider reset FTP back to 200; harmless.
- ["20 min" is a label, not computed] → at default settings a rider near the default FTP fails around minute 14 of steps, ~20 min with warm-up.

## Assumptions

- "Can't hold the step" = power under 80 % of the step target for 10 recorded seconds.
- "3 times at most" counts answers (Ramp test or Later); a nudge ignored without an answer stays.
- The estimate also shows when the rider ends the test with Finish before failing.
- The difference is against the profile FTP when the report is viewed, so after "Use as FTP" it reads +0 W on reopening from the history.
