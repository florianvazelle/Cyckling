# Proposal

## Why

Result messages are written into a red `UI.error_label` on each screen, so a success such as "Imported the map pack France." shows in red like a failure. They never clear, and each screen puts them in a different place. Trainer messages ("KICKR disconnected.", "KICKR reconnected.") reach only the devices and ride screens, and only while one of them is open. Nine screens use three visual styles and none of them knows whether a message is good or bad news.

## What Changes

- A new app-wide notification layer above every scene shows one short message at a time, with a kind (ok, info, warn, error) that sets its colour and icon. It fades in and out, ok and info messages dismiss themselves, and screen readers announce it.
- A screen raises a notification with one call, from text and a kind or from an `{ok, message}` result like the ones `RidePacks.import`, `RouteLibrary.import_gpx` and `WorkoutImport.parse` already return.
- **BREAKING (internal)**: `Trainer.message` carries a kind (ok for reconnected and ERG is back, warn for disconnected, error for failures), and the notification layer listens to it, so trainer messages show on every screen.
- These move to notifications: import, save, delete and export results on the routes, workouts, history and ride report screens. Also the devices screen's trainer messages, the ride screen's message line (`_say`/`flash`: camera view name, "Hold to finish", ramp test over) and the route editor's refused-tap hints on the map.
- Form validation stays inline next to its form: workout editor steps, profile name, FTP range. Those labels keep their red style.
- Remove the per-screen result labels and `UI.show_result` (added on the routes screen in the previous fix) once their callers use notifications.

## Capabilities

### New Capabilities
- `notifications`: app-wide transient messages. Covers their kinds and colours, one-at-a-time replacement, lifetime, placement on small windows, motion and screen-reader announcement, and which messages go through them rather than inline labels.

### Modified Capabilities
- `trainer-connection`: connection messages are shown as notifications on whatever screen is open, marked as good or bad news.

## Impact

- New: a `Notify` autoload (CanvasLayer) in `project.godot`.
- `scripts/trainer_service.gd`, `scripts/ble_device.gd`: the `message` signal gains a kind. Tests that connect to it (`tests/test_trainer.gd`, `tests/trainer_check.gd`) change with it.
- Screens: `routes_screen`, `workouts_screen`, `devices_screen`, `history_screen`, `ride_report`, `ride_screen`, `route_editor`, `free_ride_world` (calls `_hud.flash`).
- `tests/hud_fit_check.gd` and `tests/ui_check.gd` must cover the layer at 593×356 logical.
- Translations: no new strings except the screen-reader labels, if any.
