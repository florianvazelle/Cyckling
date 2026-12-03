# Proposal

## Why

Cyckling runs on laptops, Chromebooks, tablets and the web, but it has one fixed graphics level, no way to see or fix a slow frame rate, no full screen switch, and keeps rendering at full speed while a ride is paused. The keyboard is undocumented, a page-turner remote only half works, there is no way to try the app without a trainer in a few minutes, no way to share a ride as a picture, and nothing small to look forward to on a ride. The TODO's "Performance and platforms" items plus the "reward loop without accounts" item cover these, all offline and without accounts.

## What Changes

- Graphics presets Low / Medium / High in a new "Graphics & display" card on the profile screen, with "Pick for this computer" and an FPS counter switch. A ride that stays under 45 fps offers once to drop one level.
- Dynamic resolution: the 3D world renders at a lower resolution while a ride stutters and goes back up when it recovers. A paused ride caps the frame rate so it does almost no work.
- A full screen switch in the same card (desktop and web), and on the web a short "install as an app" hint on Home, shown at most 3 times.
- Keyboard: "?" opens a card listing every ride key. Up/Down and Page Up/Down are one pair of "harder / easier" keys, so a page-turner remote works from the saddle. While virtual shifting is in use both pairs shift gears (this replaces the Page-Up-only shifting rule's exclusivity; see design.md). On touch screens the key hints and "?" button are hidden, and every key action has a HUD button.
- Demo mode from Home: pick free ride, a workout or a climb; it uses the simulated trainer pedalling on its own, ends after 15 minutes (or earlier with Finish), and shows the report with a demo note that includes the measured average FPS. Demo rides are not saved.
- Ride card: a "Share" button on the report makes a square PNG with up to 4 chosen numbers in one of 3 looks, delivered like the .fit export.
- Rewards: 1 cookie per 5 km. A cookie earned during a hard effort is announced on the HUD only once the effort eases; the report shows the count.
- Out of scope: per-setting graphics menus (shadows, MSAA, etc.), a native PWA install prompt, remappable keys, uploading or posting the ride card anywhere, reward totals across rides, achievements.

## Capabilities

### New Capabilities
- `graphics-and-display`: graphics presets, automatic pick, frame rate measurement and counter, low frame rate offer, dynamic resolution, idle work while paused, full screen, and the web install hint.
- `ride-keys`: the ride's keyboard keys, the "?" key list, page-turner support, and touch equivalents.
- `demo-mode`: a short, unsaved ride on the simulated trainer to try the app, with its end summary and measured FPS.
- `ride-card`: the shareable PNG made from a ride's report.
- `ride-rewards`: the countable reward per distance, its held-back HUD announcement and its place on the report.

### Modified Capabilities
- `trainer-connection`: the simulated trainer's keyboard rule now follows the shared harder/easier keys (Page Up/Down too, and gears first while virtual shifting is in use).

## Impact

- New: `scripts/graphics.gd` (autoload `Graphics`), `scripts/ride_keys.gd`, `scripts/ride_rewards.gd`, `scripts/demo.gd`, `scenes/ride_card.gd`.
- Changed: `project.godot` (autoload), `scenes/profile_screen.gd`, `scenes/main_menu.gd`, `scenes/ride_screen.gd`, `scenes/free_ride_world.gd`, `scenes/ride_report.gd`, `scripts/simulated_trainer.gd` (keyboard moves to the ride screen), `scripts/activity_export.gd` (generic byte delivery for PNG).
- Settings: new `user://graphics.json` (preset, fps counter, full screen, install hint count).
- Strings: French rows in `assets/i18n/strings.csv`.
- Tests: new `tests/test_graphics.gd`, `tests/test_sharing.gd`; `tests/test_trainer.gd` (simulated trainer keyboard test moves to the key routing).
- Siblings: `riding-hud-extras` (V camera key) adds its key to the same key table; `ride-start-and-recovery` auto-pause reuses the paused idle; `ftp-ramp-and-report` also touches the report — this change only adds a cookie line and a Share button, and modifies no ride-report requirement.
