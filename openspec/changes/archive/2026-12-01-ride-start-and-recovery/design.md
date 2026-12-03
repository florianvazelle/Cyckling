# Design

## Context

- `RideRecorder` (`scripts/ride_recorder.gd`, autoload `Recorder`) ticks once a second, has `IDLE/RECORDING/PAUSED`, logs every sample and event to `user://rides/current.jsonl` (flushed every 10 lines) and `recover()` rebuilds the ride from it. `scenes/main_menu.gd::_offer_recovery` offers Recover (save to history) or Discard.
- `scenes/ride_screen.gd::_on_start` starts the recorder from the Start button and creates the `WorkoutPlayer`; the player advances one second per `Recorder.ticked`, so it already holds while paused.
- `TrainerService` (`scripts/trainer_service.gd`, autoload `Trainer`) pushes `live_values()` to the recorder every frame. `BleDevice.values` keeps the last decoded values until `on_disconnected()` clears them, so a device that stops sending without disconnecting freezes its last numbers. `_on_disconnected` only reports the drop; nothing reconnects. `_on_connected` decides the device kind from `_scan_kind`.
- `FreeRideWorld` integrates distance only while recording; with no route it rides `Route.generated(randi())`.

## Goals / Non-Goals

**Goals:** the five TODO items with the least new state: one pedalling rule shared by start, auto-pause and resume; one prompt function; one optional note line type in `current.jsonl`.

**Non-Goals:** a settings switch for auto-pause or its delay; tuning per trainer brand; resuming the same generated road (the indoor road is regenerated, only distance/time carry on); restoring free-ride ERG/level targets; reconnecting on web after a page reload without a tap (Web Bluetooth needs a user gesture).

## Decisions

1. **One pedalling rule.** `RideRecorder.is_pedalling(values)` is true when power or cadence is a number above 0. It decides the first-stroke start (ride screen) and auto-pause/resume (recorder). Alternative: thresholds like 20 rpm / 30 W. Rejected: the TODO says "at 0", and power-only meters with no cadence must still count.

2. **Start lives in the ride screen, auto-pause in the recorder.** `ride_screen._process` calls the existing `_on_start()` when `Recorder.state == IDLE` and `is_pedalling(Trainer.live_values())`; the Start button is removed. `RideRecorder.tick()` counts still seconds while recording and calls `pause()` at `AUTO_PAUSE_SECONDS = 3`, setting `auto_paused = true`; while `auto_paused`, a pedalling tick calls `resume()`. `pause()` called by the user clears `auto_paused`, so a manual pause needs a manual resume. The 3 still samples before the pause are kept (they are real zeros).

3. **Spikes are dropped in `BleDevice.on_notified`.** After decoding, a power above `MAX_POWER_W = 3000` is replaced by the previous value. That covers FTMS and Cycling Power the same way and keeps the recorder unaware.

4. **Quiet = no notification for 3 s.** `TrainerService` stamps `device.last_data_at = clock.call()` in its `notified` handler (the clock is already injectable for tests). `is_quiet()` is true when the trainer is a `BleDevice` that has sent data and is disconnected or silent for `QUIET_SECONDS = 3`. `live_values()` drops the trainer's values while quiet, so auto-pause follows naturally. Before the first notification the device is not "quiet", so a freshly paired meter shows "Start pedalling to begin".

5. **Prompt text is a pure function.** `HudFormat.ride_prompt(state, auto_paused, quiet) -> String` returns "" or one of the three prompts (quiet wins). The ride screen puts a non-empty prompt in `_banner` and skips the usual banner text; `update_route` likewise leaves the banner alone while a prompt shows.

6. **Continue uses note lines in `current.jsonl`.** `RideRecorder.note(key, value)` sets `ride[key]` and logs `{"note": {key: value}}`; `recover()` applies notes in order, so the last one wins and old files without notes still recover. The ride screen notes:
   - `trainer`: `"simulated"` or the BLE id, at start;
   - `route`: the route id (new `RouteLibrary.selected_id`, set in `routes_screen._ride`), at start;
   - `workout`: `{name, segments, start, offset, elapsed, at}` at start and after skip, +1 min and intensity changes, where `at` is the sample count when noted. On restore, `elapsed = note.elapsed + (samples − at)`, which is exact because the player ticks once per stored sample.
   `RideRecorder.continue_ride(ride)` installs the recovered ride, opens a pause at `ride.elapsed`, logs it, sets `PAUSED` with `auto_paused = true`, and starts the timer; it keeps appending to the same `current.jsonl`. The recorder's existing `ride.workout` stays the report's source, so the report keeps working (extra keys are ignored).
   Alternative: snapshot the full state every tick. Rejected: segments in every line bloat the file; changes are rare.

7. **Restore in the existing screens.** `main_menu._offer_recovery` gets Continue as the OK button, with Save and Discard as extra buttons. Continue sets `WorkoutLibrary.selected` / `RouteLibrary.selected` from the notes, calls `continue_ride`, and goes to `free_ride`. `ride_screen._ready` sees `Recorder.state != IDLE` and calls a new `_start_workout(note)` (split out of `_on_start`) that uses `WorkoutPlayer.resume_at(elapsed, offset)`: it sets `elapsed` and walks `index` forward without emitting laps (the laps are already in the recovered ride). `FreeRideWorld._ready` sets `distance` to the last recorded distance when the recorder is not idle. The trainer note picks `use_simulated()` or, for a BLE id equal to `Trainer.remembered.trainer.id`, starts `Trainer.scan("trainer")` (the remembered device auto-connects on desktop and Android); on web, where ids don't survive a reload, the HUD info card shows a "Reconnect" button (`Trainer.scan.bind("trainer")`) while no trainer is connected. The simulated fallback in `_ready` is skipped when a BLE trainer was noted, so the info card must handle `Trainer.trainer == null` (it shows the remembered name). Until the trainer connects the ride stays paused and the prompt reads "Paused · Start pedalling to resume".

8. **Calm reconnection in `TrainerService`.** On an unexpected disconnect, `_reconnect[id] = {kind, name, attempt, next_at}` with delays `[2, 4, 8, 16, 30]` (last repeats). `_process` calls `backend.connect_device(id)` when `clock ≥ next_at`, then schedules the next delay before any answer, so a hanging connect never stacks attempts. `failed` messages for an id in `_reconnect` are swallowed. `_on_connected` takes kind and name from `_reconnect` when present (instead of `_scan_kind`/`found`), erases the entry and emits "%s reconnected.". `disconnect_kind` and `_drop` erase the entry. `_on_connected` must drop the old device before storing the new one, because `_drop` erases `_devices[old.id]` and the id is the same on reconnect.

## Risks / Trade-offs

- [A trainer that reports small power while coasting delays auto-pause] → acceptable; it pauses once readings reach 0 or go quiet.
- [Up to 10 s of samples are lost on a crash because flushes happen every 10 lines] → unchanged from today; notes and pause lines are logged through the same buffer. Notes call `_flush()` immediately since they are rare.
- [Native and Android backends may need a fresh scan to reach a device by id] → the reconnect attempt calls `connect_device(id)`; if a backend can't connect an unseen id, task 3.3 switches that backend's attempt to the remembered-device scan path, which already auto-connects.
- [Existing tests tick the recorder without pedalling values] → they would now auto-pause; those tests are given pedalling values as part of task 1.2.
- [Removing the Start button changes the HUD driven runs] → the driven runs press Up on the simulated trainer instead.

## Assumptions (made without asking)

- "A few seconds" for auto-pause = 3 s; quiet = 3 s without data; spike limit = 3000 W exactly (3000 W is kept).
- Pedalling = power or cadence above 0, no threshold.
- Continue resumes paused; the rider's first pedal stroke restarts the clock.
- The indoor generated road is not reproduced on Continue; only time, distance, samples, laps and the workout carry on.
- On web after a reload, the rider taps Reconnect once; automatic reconnection on web covers only drops within a session.
- Reconnection runs for any dropped device (trainer, strap, controller), in or out of a ride.
