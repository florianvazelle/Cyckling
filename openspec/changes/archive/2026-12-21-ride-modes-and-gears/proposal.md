# Proposal

## Why

The three ride modes (free ride, workout, real road) drive the trainer in ways that don't fit together. Virtual gears exist but are hidden behind a Devices switch that is off by default, so on a free ride or a real road + and − do nothing on a real trainer, and nothing tells the rider whether gears are on. The only view of what the trainer is told is a card shown in debug builds. The free ride ERG switch holds fixed watts while the avatar still slows on every procedural climb. Workout free ride blocks and short sprints can't be ridden by feel the way Zwift riders expect. Bike weight is a profile field few riders know, although it belongs to the bike.

## What Changes

- Virtual shifting is on by default on compatible hardware: any trainer that takes commands (FTMS or simulated); a Zwift Cog can't be detected, so the trainer decides. Gears are then in use whenever ERG is off: free ride, real road, and workouts with ERG off. The Devices switch stays, shown only with a compatible trainer, to turn it off. It is stored under a new key, so the `false` older builds saved is ignored.
- The home screen's device pill shows a cassette icon when virtual shifting is on, in small windows too.
- New in-ride debug view: a HUD panel hidden by default, shown and hidden with F3, in debug and release builds. It shows the virtual shifting state (and why it is off), the gear and its watts target, and the last trainer command, which replaces the card only debug builds showed.
- The HUD gear card ("Gear 12/24", − +, a bar per gear) shows whenever gears are in use. A ride controller (Zwift Click and others), the arrow and Page keys, and the HUD − + shift.
- The ERG switch leaves the free ride HUD and moves into workouts. It is on at the start of every workout. With ERG off, a workout uses road grade × difficulty and gears, and the block target stays on the power tile as a guide.
- Workout free ride blocks (`.zwo` FreeRide) are kept as free ride blocks instead of a 50 % FTP ERG block. They, and the short sprint blocks ridden on feel, use grade and gears instead of a fixed resistance level.
- The resistance level mode (0–100 %) is no longer used and is removed.
- Unchanged and now stated: cadence and power are always the trainer's real values. Virtual speed comes from real power, the full road grade and mass, so workout hills slow the avatar without reaching the trainer in ERG. Below 100 % difficulty the trainer feels grade × difficulty while speed uses the full grade (as Zwift does).
- **BREAKING**: bike weight leaves the rider profile. It comes from the bike chosen in My rider: the generic bike weighs 9 kg, and a bundled bike may set its own weight (missing means 9 kg). Values already saved in a profile are ignored. The My rider bike picker shows each bike's weight once bikes differ.
- The simulated trainer's effort becomes the pretend rider's cadence in rpm. With gears in use, gear × cadence gives the power, the same way as on a real trainer.

## Capabilities

### New Capabilities

- `debug-view`: an F3 HUD panel, in every build, showing virtual shifting state and trainer commands.

### Modified Capabilities

- `virtual-shifting`: switch on by default and shown only with a controllable trainer; in use whenever it is on, a controllable trainer is connected and ERG is off, in every ride mode; gear card shown whenever in use; shown on the home screen's device pill.
- `trainer-control`: resistance level mode removed.
- `workout-player`: ERG switch in workouts, on at the start; with ERG off, grade and gears drive the trainer; free ride blocks and on-feel sprints ride on gears.
- `workout-import`: `.zwo` FreeRide blocks kept as free ride blocks.
- `ride-hud`: the control card's pair follows the new rules, the free ride ERG/level switch is replaced by the workout ERG switch, "Your effort" sets cadence, and "On feel" also covers free ride blocks.
- `ride-keys`: harder and easier shift whenever gears are in use; simulated effort changes in rpm.
- `ride-controllers`: shift and + − buttons follow the new rules; no free ride ERG target.
- `trainer-connection`: simulated trainer effort is cadence; with gears its power comes from gear and cadence.
- `free-ride`: mass uses the chosen bike's weight; with gears in use the grade shapes the gear's power target; workout hills slow the avatar only.
- `demo-mode`: the hands-off demo pedals at a cadence and gear that give about 70 % of FTP on the flat.
- `rider-profile`: bike weight removed from defaults, validation and per-profile data; virtual shifting stays in the per-profile ride-feel settings.
- `bike-catalog`: each bike has a weight (generic 9 kg, optional `weight_kg` in a bundled bike's record), shown in the My rider picker once bikes differ.

## Impact

- Code: `scripts/trainer_service.gd` (gear rule, modes, settings, mass), `scripts/ride_keys.gd`, `scripts/simulated_trainer.gd`, `scripts/workout_player.gd`, `scripts/workout_import.gd`, `scripts/rider_profile.gd`, `scripts/bike_catalog.gd`, `scripts/demo.gd`, `scenes/ride_screen.gd`, `scenes/devices_screen.gd`, `scenes/main_menu.gd`, `scenes/profile_screen.gd`, `scenes/my_rider.gd`, `scenes/free_ride_world.gd`.
- Stored data: virtual shifting moves to a new `gears` key in `settings.json`; the old `virtual_shifting` key and `bike_kg` in profiles are no longer read. Workouts imported earlier keep their 50 % FTP block in place of a free ride block until imported again.
- UI text: new strings (the workout ERG switch, bike weight in the picker, effort in rpm, the home pill's tooltip, the debug view's labels and its Keys card line) need French rows in `assets/i18n/strings.csv`. The bike weight field's string goes.
- Tests: `tests/test_profile.gd`, the trainer service, ride keys, workout player and import tests, `tests/hud_fit_check.gd` (gear card in a workout beside Skip and +1 min) and `tests/ui_check.gd` (F3 debug view, home pill).
