# Proposal

## Why

A ride today starts with a button and keeps its clock running whatever happens: the rider has to press Start before pedalling, stopping for a drink records zeros, a Bluetooth drop records nothing and never reconnects, a stale or glitchy power meter keeps feeding wrong numbers, and a crash or page reload can only save the ride as it was, not carry on. These are the "Next" items in `TODO.md` that make a ride hold together without the rider babysitting it.

## What Changes

- The ride starts on the first pedal strokes. Until then the clock, distance and workout wait and the HUD says "Start pedalling to begin". The Start button goes away (Back stays while waiting).
- Auto-pause after 3 s with no power and no cadence (or no data at all); auto-resume as soon as the rider pedals. A manual pause still needs a manual resume.
- Power readings over 3000 W are ignored. A connected source that stops sending for 3 s is treated as having no data (its last values are no longer reused), and the HUD says "Your power meter went quiet" instead of "Start pedalling".
- After a crash or a reload, the recovery offer gains **Continue**: the ride goes back to the ride screen in the same place (same workout block and second, intensity offset, same route at the same distance, same trainer), paused until the rider pedals. Save and Discard stay.
- A device that drops is reconnected by itself with a calm backoff (2, 4, 8, 16, then every 30 s, one attempt at a time, no message per failed attempt), until it is back or the user disconnects it.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `ride-recording`: start on pedalling, auto-pause/auto-resume, and continuing an interrupted ride in the same place (modifies "Recording survives interruption").
- `trainer-connection`: power spike filter, quiet-source detection, and calm automatic reconnection (modifies "Connection state and last device").
- `ride-hud`: the start, auto-paused and quiet prompts.

## Impact

- `scripts/ride_recorder.gd` (auto-pause, notes in `current.jsonl`, continue), `scripts/trainer_service.gd` (quiet detection, reconnection), `scripts/ble_device.gd` (spike filter), `scripts/workout_player.gd` (resume at a position), `scripts/hud_format.gd` (prompt text).
- `scenes/ride_screen.gd` (pedal start, prompt, restore), `scenes/main_menu.gd` (Continue), `scenes/free_ride_world.gd` (restore distance), `scenes/routes_screen.gd` / `scripts/route_library.gd` (remember the route id).
- `current.jsonl` gains `note` lines; older files still recover (notes are optional).
- New English/French rows in `assets/i18n/strings.csv`; tests in `tests/test_recording.gd`, `tests/test_trainer.gd`, `tests/test_workouts.gd`.
