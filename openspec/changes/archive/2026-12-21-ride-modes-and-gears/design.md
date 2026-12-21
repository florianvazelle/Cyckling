# Design

## Context

All three ride modes run in `free_ride_world.gd` (`generated = route == null`; a workout is a generated ride with `WorkoutLibrary.selected`). `TrainerService` holds the control mode (`LEVEL`, `ERG`, `SIMULATION`) and, in `_apply_mode`, turns it into one FTMS command at most every 0.5 s. Virtual gears already exist: in `SIMULATION`, with the `virtual_shifting` setting on and a cadence, it sends `gear_watts(gear, cadence, mass, scaled grade)` as an ERG target. `gears_active()` gates the HUD pair, `RideKeys.target` and controller shifting. `WorkoutPlayer._apply` switches between `ERG` and `LEVEL` (on-feel blocks). Virtual speed is `RidePhysics.step` on real power and the full grade. `rider_mass_kg` is set every frame from `Profile.data.weight_kg + bike_kg`.

The behaviour to reach is in the specs. This document covers how.

## Goals / Non-Goals

**Goals:**
- One rule for gears: `SIMULATION` on a controllable trainer, with the Virtual shifting switch on (the default), means gears. Every other piece (HUD pair, keys, controller, simulated trainer) follows `gears_active()` as it already does.
- Keep the existing ERG emulation of gears and the existing speed physics unchanged.

**Non-Goals:**
- Shifting the simulation grade per gear, or the FTMS wheel circumference command (both were considered in exploration and set aside).
- Converting workouts imported before this change: their FreeRide blocks stay 50 % ERG blocks until imported again.
- Showing the gear's virtual wheel speed anywhere: speed stays power physics.
- Detecting a Zwift Cog: it is a plain sprocket with no radio.
- Opening the debug view on phones and tablets, which have no F3 key.

## Decisions

### Two control modes, gears derived from them
`TrainerService.Mode` becomes `{ ERG, SIMULATION }`; `LEVEL`, `level`, `set_level` and the level branch of `_send` go. `gears_active()` becomes `virtual_shifting` and controllable, connected, `mode == SIMULATION`, with `virtual_shifting` defaulting to true. `_apply_mode` in `SIMULATION` sends gear watts whenever cadence is known, the scaled grade otherwise (unchanged fallback).
*Alternative*: no switch at all. Rejected by the rider: on by default, but it must be possible to turn off.

### The workout ERG switch lives in WorkoutPlayer
`WorkoutPlayer` gets `erg := true`, set in its constructor so every workout starts in ERG, and a setter the HUD switch calls. `_apply` sends ERG with the block target only when `erg` is on and the block is not ridden on gears; otherwise it sets `SIMULATION` once, which makes gears active. The intensity offset stays on the player and applies again when ERG comes back. The switch is not saved anywhere.
*Alternative*: keep ERG state in `TrainerService.mode` only. Rejected: a free ride or sprint block switches the mode by itself, and the rider's choice must survive it.

### Free ride blocks carry a flag
`.zwo` FreeRide becomes `{"duration", "from": 50, "to": 50, "free": true}`. Graph, IF and TSS keep reading `from`/`to`, so they count it at 50 % unchanged. `WorkoutPlayer.is_on_feel` becomes "free, or shorter than 40 s and above 100 % FTP"; the HUD's "On feel" badge and the player both use it. `WorkoutLibrary` loading of imports (line 124 maps only duration/from/to) must keep `free`, and `save_import` must write it.

### Bike weight from the look, read once per ride
`BikeCatalog.weight(id)` returns 9.0 for the generic bike, else the record's `weight_kg` when it is a number in 3–30, else 9.0. `TrainerService` gets `bike_kg := 9.0`; `free_ride_world.gd`, which already loads the look at line 115, sets `Trainer.bike_kg` from it. `_process` uses `weight_kg + bike_kg`. Reading the bike record every frame would hit the disk.
*Alternative*: keep a bike weight in the profile, defaulting from the bike. Rejected by the rider: weight belongs to the bike.

### Simulated trainer: effort is cadence
`effort` now means rpm (0–150). `values.cadence = effort`; `values.power = _erg` while pedalling, else 0. It no longer reports `effort` as power: with gears it gets gear watts computed from its own cadence, and in ERG the target. `set_simulation` (sent only when there is no cadence, so not while pedalling) gives 0 W. Effort steps become 5 rpm in `RideKeys.apply` and the HUD pair. The demo sets cadence 85 and picks the gear whose `gear_watts` on the flat at 85 rpm is closest to 70 % of FTP.

### Settings and profile clean-up
`virtual_shifting` stays in `TrainerService` but is read from and saved under a new `gears` key, defaulting to true; the old `virtual_shifting` key is ignored, because every existing `settings.json` holds `false` from the old default. The Devices screen switch stays and is shown only while `trainer` is controllable and connected. `bike_kg` leaves `RiderProfile.DEFAULTS`, `RANGES`, `LABELS` and the Profile screen pair (`["weight_kg", "bike_kg"]` → rider weight alone, keeping the two-column layout with FTP and max heart rate). Old keys in stored files are ignored, not deleted, so going back to an older build loses nothing.

### Home pill and debug view
`main_menu.gd`'s `_device_row` adds a cassette icon (`assets/ui/icons/gears.svg`, side view of sprockets so it differs from the settings cog) and the › after it, in room kept at the pill's right, when `Trainer.virtual_shifting` is on and the trainer is controllable and connected. Small windows hide the name but keep both. The debug view is the existing `_build_debug` card, now built in every build (the `OS.is_debug_build()` gate goes), hidden at start, toggled by F3 in `ride_screen._input` next to the Keys key, and listed in the Keys card. Its label is updated in `_on_tick` only while visible. A `TrainerService.gears_off_reason()` ("" when gears are in use) gives the reason text, so the view needs no knowledge of the rule.

## Risks / Trade-offs

- [Riders whose trainer answers ERG slowly now get gears by default] → Gears fall back to the grade simulation without cadence, and the Devices switch turns them off.
- [Resetting every rider to on ignores riders who had turned it off on purpose] → Accepted: the old default was off, so a stored `false` almost always means never touched.
- [Gear card in a workout beside Skip and +1 min may overflow the 800×480 HUD] → `tests/hud_fit_check.gd` gets a workout-with-ERG-off case; compact layout fixes go in the same task.
- [Simulated trainer power now depends on gear and road, so tests and the demo that expected "Up 20 times = 200 W" change] → Tests are rewritten around cadence; the demo picks its gear from FTP.
- [Imported workouts keep 50 % ERG in place of free ride blocks] → Accepted; re-importing fixes them.
- [`ride_screen.gd` builds the ERG switch only for free rides today] → The switch moves to the workout branch; its toggle calls the player, not `Trainer.set_mode`.

## Migration Plan

No data migration. Stored `virtual_shifting` and `bike_kg` are simply no longer read; virtual shifting starts on under the new `gears` key. Rollback is reverting the commit; older builds still find their keys.
