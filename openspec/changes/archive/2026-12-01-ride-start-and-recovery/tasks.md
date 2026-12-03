# Tasks

## 1. Start on pedalling and auto-pause

- [x] 1.1 Add `RideRecorder.is_pedalling(values)` and auto-pause/auto-resume in `RideRecorder.tick()` (`AUTO_PAUSE_SECONDS = 3`, `auto_paused` flag cleared by a user `pause()`); verify new tests in `tests/test_recording.gd`: 60 s stop pauses after 3 s and stores no samples while paused, first pedalling tick resumes, a manual pause is not resumed by pedalling, power-only values (no cadence) count as pedalling
- [x] 1.2 Give pedalling values to existing tests that tick without them (`tests/test_workouts.gd`, `tests/test_audio.gd`, `tests/test_trainer.gd` as needed); verify `godot --headless -s tests/run_tests.gd` reports 0 failures
- [x] 1.3 In `scenes/ride_screen.gd`, remove the Start button and call `_on_start()` from `_process` when the recorder is idle and `RideRecorder.is_pedalling(Trainer.live_values())`; verify by a driven run with the simulated trainer: the clock stays at 0:00 until Up is pressed, then the workout starts at its first second

## 2. Spikes, quiet source and prompts

- [x] 2.1 In `BleDevice.on_notified`, keep the previous power when a reading is above 3000 W; verify a `tests/test_trainer.gd` test (240 W then a 65 000 W Cycling Power notification leaves 240 W)
- [x] 2.2 Stamp `last_data_at` in `TrainerService`'s `notified` handler, add `is_quiet()` (`QUIET_SECONDS = 3`, only after the first notification) and drop the trainer's values from `live_values()` while quiet; verify a test with the injected clock: values absent 3 s after the last notification, back on the next one, and a recorder fed by the service auto-pauses
- [x] 2.3 Add `HudFormat.ride_prompt(state, auto_paused, quiet)` and use it in `ride_screen._process` and `update_route` (prompt replaces the banner text); replace "Press Start" / "Free ride · Press Start, then ride" uses; add English/French rows to `assets/i18n/strings.csv` for "Start pedalling to begin", "Paused · Start pedalling to resume", "Your power meter went quiet"; verify unit tests of `ride_prompt` for each state, `tests/test_language.gd` passes, and a 800×480 HUD screenshot shows no layout check problems

## 3. Calm reconnection

- [x] 3.1 In `TrainerService`, keep `_reconnect[id]` on unexpected disconnect, attempt `backend.connect_device(id)` from `_process` with delays 2, 4, 8, 16 then 30 s, swallow `failed` messages for those ids, stop on `disconnect_kind`/`_drop`; verify a `FakeBackend` test with the injected clock counts attempts at 2, 6, 14, 30, 60 s, at most 25 in 10 minutes, no messages per failure, none after the user disconnects
- [x] 3.2 Make `_on_connected` use the kind and name from `_reconnect`, drop the old device before storing the new one (same id), re-apply the mode and emit "%s reconnected." (add the French row); verify a test: FTMS trainer drops during a ride, reconnects, control is requested again, the ERG target is resent, the ride auto-pauses and resumes with the workout position unchanged
- [x] 3.3 Check that `NativeBleBackend`, `AndroidBleBackend` and `WebBleBackend` can `connect_device` a known id after a drop (read the native/plugin sources; web reuses the chosen `BluetoothDevice`); if one can't, make its attempt go through the remembered-device scan instead; verify by stating the outcome per backend in the task note and, where hardware is at hand, a power-cycled trainer reconnecting
  - Note: desktop (btleplug) keeps every found peripheral in its map, so `connect_device(id)` works after a drop. Web keeps the chosen `BluetoothDevice` in the shim and `open(id)` reconnects its GATT server (checked with the fake device). Android lost the device when another scan cleared `found`; `connectDevice` now falls back to `getRemoteDevice(id)` (the id is the MAC address). The Android plugin was not rebuilt here and no hardware was at hand.

## 4. Continue after a crash or reload

- [x] 4.1 Add `RideRecorder.note(key, value)` (sets `ride[key]`, logs `{"note": …}` and flushes) and apply notes in `recover()`; add `RideRecorder.continue_ride(ride)` (opens a pause, `PAUSED` with `auto_paused`, timer started, appends to the same file); verify tests: a ride with notes recovers them, an old file without notes still recovers, continue then pedal then finish gives one ride with the earlier samples, the gap as a pause and no duplicated lines
- [x] 4.2 Add `WorkoutPlayer.resume_at(elapsed, offset)` (sets index without laps) and split `_start_workout(note)` out of `ride_screen._on_start`; note `workout` at start and after skip, +1 min and intensity changes, `route` (new `RouteLibrary.selected_id` set in `routes_screen._ride`, cleared in `FreeRideWorld._exit_tree`) and `trainer` at start; verify a `tests/test_workouts.gd` test: resume 2 min into block 3 at +5 % gives the same index, `block_time_left()` and target as before the interruption, with no new laps
- [x] 4.3 In `main_menu._offer_recovery`, make Continue the OK button with Save and Discard as extra buttons (French rows for "Continue" and "Save" if missing); Continue sets the selected workout/route from the notes, calls `continue_ride` and opens `free_ride`; `ride_screen._ready` restores the player when the recorder is not idle, skips the simulated fallback when a BLE trainer was noted (info card shows the remembered name and a Reconnect button while unconnected), and scans for the remembered trainer; `FreeRideWorld._ready` sets `distance` from the last sample; verify driven runs: kill the app mid-workout and mid-route, relaunch, Continue, and check block, second, offset and route distance match, then finish and see one ride in the history

## 5. Integration

- [x] 5.1 Run the full suite and the web build at 1280×720 with the fake Bluetooth trainer: pedal to start, stop to auto-pause, drop and wake the fake trainer, reload the page and Continue; verify 0 test failures, no console errors, and screenshots of the three prompts

## Workflow follow-up

- Tick the five "Next" items in `TODO.md` once applied.
- Sync specs and archive after the tasks pass.
