# Tasks

## 1. Notification layer

- [x] 1.1 Add `scripts/notify.gd` (CanvasLayer, layer 129) with `say(text, kind, seconds)`, `result(dict)` and `clear()`, register it as the `Notify` autoload after `Trainer` in `project.godot`, and run `godot --headless --import`. Verify the app starts with no script errors.
- [x] 1.2 Build the box: themed panel, kind icon and label per kind, autowrap, width cap, click-through outside the box, dismiss on click and on `ui_cancel` when no modal is open. Lifetimes: 3 s for ok and info, the caller's seconds when given, none for warn and error, and the same text and kind restarts the timer. Fades with `UI.fade_visible`. Add a frame-driven `-s` check (in `tests/ui_check.gd` or a new `tests/notify_check.gd` run by `just test`) covering: ok gone after its lifetime, error still there after 10 s, a newer notification replaces the old, an identical one does not stack, a click outside reaches a button.
- [x] 1.3 Placement through the `notify_anchor` group: `UI.footer` registers itself as "above", and with no anchor the box goes to the bottom centre. Re-place on window resize. Verify with a `tests/notify_check.gd` case that a long error at 593×356 stays inside the window and above the footer.
- [ ] 1.4 Set `accessibility_live` (assertive for warn and error, polite for ok and info) and check by hand with Orca on Linux that a notification is read. Record the result in design.md Open Questions.

## 2. Trainer messages

- [x] 2.1 Change `TrainerService.message` to `(text, kind)` with the kinds from design.md (reconnected and ERG back ok, disconnected warn, refused or failed error), and connect it in `Notify._ready`. Update the handlers in `tests/test_trainer.gd` and `tests/trainer_check.gd`, and add asserts that reconnected is ok and disconnected is warn. Verify `run_tests.gd` reports 0 failures.
- [x] 2.2 Devices screen: drop its `_message` label and its `Trainer.message` connection. Verify in `tests/ui_check.gd` that the devices screen builds and fits with no message label.

## 3. Screens

- [x] 3.1 Routes screen: GPX and map pack import and "This route can't be read." go through `Notify.result` / `Notify.say`. Remove `_message` and `UI.show_result`. Keep the "New route" refresh from the previous fix. Verify by importing a pack in the app: green notification, and New route is enabled.
- [x] 3.2 Workouts screen: the file import result (`WorkoutImport.parse`) goes through `Notify.result`. Remove `_message`. Verify with a bad file: red notification, nothing added.
- [x] 3.3 History screen and ride report: "can't be read", save, delete and export errors, and the "Use as FTP" refusal go through `Notify.say(..., "error")`. Remove their result labels. Verify `ui_check.gd` passes and the ride report still fits at 800×480 (menu-screenshots skill).
- [x] 3.4 Ride screen: `_say` / `flash` call `Notify.say(text, "info", seconds)`. "Hold to finish" and the camera view name keep their 2 s. "Ramp test over…" uses the default lifetime. Register `_message_box` as an "inside" anchor, remove the `WarnLabel` and the ride screen's `Trainer.message` connection, and keep `flash` as the public entry for `free_ride_world.gd`. Verify with `tests/hud_fit_check.gd` and a world screenshot (world-screenshots skill) that the note sits in the old message line and covers no card.
- [x] 3.5 Route editor: refused-tap hints and save failures go through `Notify.say(..., "warn")`, anchored on the map. Remove the overlay `_message`. Clear the notification when a tap is accepted (`Notify.clear()`). Verify by tapping far from a road in the app.
- [x] 3.6 Check no result label is left: `grep -rn "error_label(" scenes` lists only the validation labels (workout editor, profile screen, profile picker), and `grep -rn "Trainer.message.connect" scenes` is empty.

## 4. Integration

- [x] 4.1 Run `just test` (run_tests, hud_fit_check, ui_check) and check the logs for `FAIL|failure`. Then check a French run of one notification for its translated text (menu-screenshots skill, French).
