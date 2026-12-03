# Design

## Context

- Every ride, route or not, runs in `scenes/free_ride_world.gd` (3D world, chunked scenery from `Scenery.PROPS`, `KEEP_AHEAD` chunks, camera `far = 2500`) with `scenes/ride_screen.gd` as its HUD in a CanvasLayer. Rendering is GL Compatibility on every platform.
- Settings live in small JSON files beside each autoload: `user://profile.json` (Profile), `user://audio.json` (Audio), `user://settings.json` (Trainer: grade difficulty, virtual shifting). The profile screen holds the Rider and Sound cards.
- Keys today: `SimulatedTrainer._input` turns `ui_up`/`ui_down` into effort ±10 W (any ride, even with gears in use). `RideScreen._unhandled_input` turns Page Up/Down into `_on_control("shift_up"/"shift_down")`, which shifts when `Trainer.gears_active()` and otherwise acts as + / − (zwift-cog-compatibility). So arrows and Page keys disagree: with a real trainer the arrows do nothing; with the simulated trainer in ERG, arrows change effort but Page keys change the ERG target.
- `ActivityExport.deliver` already handles web download, Android Downloads (plugin `saveToDownloads(name, mime, bytes)`) and the desktop save dialog, for bytes it encodes itself.
- The web export already has the PWA enabled (`export_presets.cfg`).

## Goals / Non-Goals

**Goals:** one small `Graphics` autoload owning presets, FPS measurement, dynamic resolution, paused idling, full screen and the install hint count; one key table shared by key handling and the "?" list; demo, ride card and cookies built on the existing ride screen, report and export paths.

**Non-Goals:** per-option graphics settings, a ride-time settings panel, reward totals across rides, saving demo rides, image upload.

## Decisions

### D1. `Graphics` autoload in `scripts/graphics.gd`, stored in `user://graphics.json`
Keys: `preset` ("low"/"medium"/"high", absent = pick on first launch), `fps_counter` (bool), `fullscreen` (bool), `install_hint_shown` (int). Own file like Audio rather than sharing `settings.json`, because `TrainerService._save_settings` owns that file's contents. A const table holds each preset's numbers:

| Preset | 3D render scale | Scenery multiplier | Chunks ahead | Camera far |
|---|---|---|---|---|
| Low | 0.6 | 0.4 (no grass tufts) | 2 | 1200 m |
| Medium | 0.8 | 0.7 | 3 | 2000 m |
| High | 1.0 | 1.0 | 3 | 2500 m |

High equals today's world, so nothing gets heavier. Render scale uses `Viewport.scaling_3d_scale` on the root viewport (the HUD is 2D and stays sharp). `FreeRideWorld` reads the multiplier, chunks ahead and far at `_ready` and when building each chunk (`maxi(1, roundi(count × multiplier))`), so a mid-ride drop takes effect on new chunks.
Alternative: a settings submenu per option — rejected, the TODO asks for three presets.

### D2. "Pick for this computer" is a pure static function
`Graphics.pick(features: Array, adapter: String) -> String`: "low" if `mobile` or `web` is among the features; "medium" if the adapter name (`RenderingServer.get_video_adapter_name()`) contains Intel, llvmpipe, SwiftShader, Mali, Adreno or PowerVR (case-insensitive list kept in a const); else "high". Testable headless. The low-FPS offer corrects a wrong guess.

### D3. Frame rate: one rolling measure, three users
`Graphics._process` counts frames and time while `Recorder.state == RECORDING` only (D5). It keeps: the last-second FPS (counter), a 30-second average (offer), and a ride-long frames/seconds total (demo note; reset in `Recorder.start` via `state_changed`). Pure helpers for tests: `next_scale(current, fps_window, preset_scale)` (−0.1 after 3 s under 45, +0.1 after 10 s over 55, clamped to [preset × 0.5, preset]) and `should_offer(avg30, preset, offered)`. The offer is a HUD card in `ride_screen.gd` (dialog-as-card, lesson 11: title line, primary "Drop to Medium", secondary "Keep"); `offered` resets per ride.

### D4. FPS counter is a muted label in the HUD's top row, updated once per second, only when the switch is on.

### D5. Paused ride idles via `Engine.max_fps = 10`
`Graphics` listens to `Recorder.state_changed`: not RECORDING → `max_fps = 10`, RECORDING → `max_fps = 0`. Outside a ride (menus) it also stays 0 so menus feel normal — the rule applies only while the free ride scene is loaded (`Graphics.in_ride` set by `FreeRideWorld._ready/_exit_tree`). The recorder's 1 s Timer and Bluetooth callbacks are unaffected by the frame cap. Auto-pause from the sibling `ride-start-and-recovery` change uses the same PAUSED state, so it idles too.
Alternative: `OS.low_processor_usage_mode` — rejected, it skips redraws but the camera lerp and HUD `_process` would still request them every frame.

### D6. Full screen and install hint
Full screen: `DisplayServer.window_set_mode(WINDOW_MODE_FULLSCREEN / WINDOWED)` from the switch (a user gesture, which browsers require). On desktop the stored value is applied at launch; on the web it is not (browsers refuse full screen without a gesture), so the switch starts off there. The profile card re-reads `window_get_mode()` on `get_viewport().size_changed` to catch Esc. Hidden on Android (already immersive).
Install hint: on web only, `JavaScriptBridge.eval("matchMedia('(display-mode: standalone)').matches")` false and `install_hint_shown < 3` → Home shows one muted line "Install Cyckling as an app: open your browser menu and choose Install." with a "×" button; showing increments the count, closing sets it to 3. No `beforeinstallprompt` handling (Godot's shell does not expose it; a text hint is enough).

### D7. One key table, handled in `RideScreen._input`; resolves the Page Up/Down conflict
`scripts/ride_keys.gd` (`class_name RideKeys`) holds `KEYS := [{keys: [KEY_UP, KEY_PAGEUP], action: "harder", text: "Harder: gear up, more effort or +"}, {keys: [KEY_DOWN, KEY_PAGEDOWN], action: "easier", ...}, {keys: ["?"], action: "help", ...}]` and `action_for(event) -> String`. `ride_screen.gd` moves its Page Up/Down handling from `_unhandled_input` to `_input` (so a focused HUD button cannot swallow arrows, which is why the simulated trainer used `_input`) and routes:
- harder/easier → `Trainer.gears_active()` ? `Trainer.shift(±1)` : simulated trainer ? `_effort(±10)` : `_on_control("plus"/"minus")`.
- help → toggle the key list card.
`SimulatedTrainer._input` is removed; its keyboard test in `tests/test_trainer.gd` moves to the routing function.

**Conflict with zwift-cog-compatibility, resolved:** its rule "Page Up/Down shift gears while virtual shifting is in use, otherwise act like + / −" is kept word for word for Page Up/Down, so the `virtual-shifting` "Shifting" requirement and its "Keyboard shifting" scenario stay true and are not modified. What changes is the arrows: they now follow the same rule (shift while gears are in use). The only behaviour that moves is the simulated trainer: with gears in use, arrows shift instead of changing effort (effort stays on the HUD's Effort − + buttons), and Page keys change effort instead of the ERG target when it is the simulated trainer. Controller buttons (`Trainer.control_pressed` → `_on_control`) are untouched, so `ride-controllers` is unchanged. This is recorded as the modified `trainer-connection` "Simulated trainer" requirement.
Riding-hud-extras' camera key (V) is expected to add one row to `RideKeys.KEYS`; the "?" list then picks it up.

### D8. Touch detection
`DisplayServer.is_touchscreen_available()`. When true: the info card hint becomes "− +: your effort" (no key names) and the "?" button is hidden. Every key already has a button (Effort − +, ERG − +, intensity − +, gear − +); the task only checks this in the layout test, no new buttons. A touch laptop with a keyboard still gets working keys, just no hints — accepted.

### D9. Demo = a normal ride with a `Demo` flag
`scripts/demo.gd` (`class_name Demo`, static vars like `WorkoutLibrary.selected`): `static var active := false`, `start(tree, choice)`:
- free ride: no route, no workout; workout: `WorkoutLibrary.selected` from template `sweet-spot-3x12` with default params; climb: `RouteLibrary.selected = RouteLibrary.load_route("alpe-dhuez")`.
- `Trainer.use_simulated()`, then `UI.go(tree, "free_ride")`.
`ride_screen.gd` checks `Demo.active` in `_ready`: sets `sim.effort = roundi(0.7 × FTP)` and calls `_on_start()` deferred; in `_process` finishes at 900 s moving time; `finish_ride` passes note `tr("Demo finished · %d fps on average at %s graphics")`. The report in mode `"demo"` shows only a primary Done that calls `Recorder.discard_current()` and goes Home; `Demo.active` is cleared there and in `FreeRideWorld._exit_tree`.
The demo choice card is built with existing `UI.card`/`UI.chip` on Home (selectable rows, one primary, one secondary, reassurance line "Nothing is saved.").
Alternative: a separate end card scene — rejected, the report already shows the summary.

### D10. Ride card is a Control rendered in a SubViewport
`scenes/ride_card.gd` (`class_name RideCard extends Control`): `numbers(ride) -> Array` (offered keys, filtering absent values), `toggle(selected, key) -> Array` (refuses a 5th), and `build(ride, keys, look)` laying out title, date, numbers via `UI.metric`, the "Cyckling" wordmark, and for the Chart look a `PowerStrip` behind. The Share card shows it scaled in the dialog; "Save image" puts a copy in a 1080×1080 `SubViewport` (`render_target_update_mode = UPDATE_ONCE`), waits `RenderingServer.frame_post_draw`, then `get_texture().get_image().save_png_to_buffer()`.
Delivery: split `ActivityExport.deliver` into encoding plus `deliver_bytes(bytes, name, mime, filter, parent, on_error)`; the PNG uses `file_name(start, bias, "png")` and mime `image/png`. Android's `saveToDownloads` already takes any mime.

### D11. Cookies are derived, not stored
`scripts/ride_rewards.gd` (`class_name RideRewards`): `count(distance_m) = floori(distance_m / 5000)`; `is_hard(power_samples, ftp)` = mean of the last 10 non-null samples > 1.05 × FTP. The HUD keeps `_cookies_announced`; on `Recorder.ticked`, if `count > _cookies_announced` and not hard, it shows "+1 cookie · %d this ride" in the existing `_message` area for 4 s and catches up. The report adds one line under the numbers from `summary.distance`. Name: "cookie" (Tour du Pain uses baguettes/croissants; a different treat avoids copying their identity).

### D12. Strings
All new user text goes through `tr()` with French rows in `assets/i18n/strings.csv`. French uses "biscuit"; singular and plural are separate keys ("1 cookie earned" / "%d cookies earned").

## Risks / Trade-offs

- [`scaling_3d_scale` support under GL Compatibility on the web may be limited] → task 2.1 checks it on the web build; if ignored there, Low still helps through scenery and view distance.
- [`Engine.max_fps` on the web is driven by requestAnimationFrame and may be ignored] → accepted; the desktop and Android win is the main goal, verified by reading `Engine.get_frames_per_second()` while paused.
- [Adapter-name heuristic misses some GPUs] → the 45 fps offer and the buttons let the rider correct it.
- [SubViewport capture yields nothing headless] → tests cover number selection and file naming; the image itself is checked by running the desktop build once.
- [Sibling `ftp-ramp-and-report` reworks the report layout] → this change only appends a cookie line and a Share button to `ride_report.gd`, easy to merge either way; no ride-report requirement is modified.
- [Removing `SimulatedTrainer._input` means arrows do nothing outside the ride screen] → the simulated trainer is only ridden on the ride screen.

## Migration Plan

No data migration: `user://graphics.json` is new; when absent the preset is picked (D2). Rollback is deleting the file and the autoload.

## Assumptions

- "Ride settings" for the full screen switch means the profile screen's new "Graphics & display" card (the app has no separate ride settings panel).
- The reward is called "cookie", earned per full 5 km, "hard" = 10 s average above 105 % FTP, and only the per-ride count is shown (no lifetime total).
- The demo uses Sweet Spot 3x12 and Alpe d'Huez, pedals at 70 % FTP, replaces any connected trainer with the simulated one (the real trainer stays remembered and can be reconnected), and is never saved.
- The ride card's 3 looks are Dark, Light and Chart; it has no map or photo.
- The low-FPS offer appears at most once per ride; the install hint at most 3 launches (lesson 10).
