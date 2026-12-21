# Design

## Context

A workout block is a dictionary `{duration, from, to}` in % FTP. A free ride block also has `free: true`, and today only the Zwift import sets it, with `from = to = 50`. `WorkoutPlayer.is_on_feel(block)` is already true for free blocks and for short sprints. The player releases ERG for both, and the HUD shows both as "on feel". Library templates expand in `WorkoutLibrary._expand_blocks`, which keeps only duration, from and to. Imports keep `free` (`workout_library.gd:126`). The selected workout carries its expanded segments, so a flag set at expansion reaches the player, the HUD, the ride chart and the resume file unchanged.

## Goals / Non-Goals

**Goals:**
- One block shape for free blocks wherever they come from (import or template), so every display path checks only `block.get("free", false)`.
- Keep a free block distinct from a short sprint in the text: "free ride" versus "on feel".

**Non-Goals:**
- Changes to the player's trainer control. `is_on_feel` already covers free blocks.
- Open-ended blocks that last until Skip. Every block keeps a known duration.
- A workout editor.

## Decisions

1. **Template syntax: `{"duration": <expr>, "free": true}`, with no power.** `_expand_blocks` turns it into `{duration, from: 50.0, to: 50.0, free: true}`, the same shape the import produces. Expanding to 50 % keeps `metrics`, `targets_per_second` and every graph's arithmetic working without a special case. The alternative, `from = to = 0` with a branch in metrics, would make IF and TSS read lower than the ride will be, and it touches more code.
2. **Peak target skips free blocks.** The library's peak stat is computed from the segments in `workouts_screen.gd`. It filters out `free` blocks, so a workout that is all free ride shows no peak ("–").
3. **Text in `HudFormat`.**
   - `block_text` returns "%d:%02d free ride" for a free block.
   - `workout_banner` uses "free ride" as the block's word in place of `zone_word`, and drops the "· target"/"on feel" tail for it.
   - The next line becomes "Next: %s free ride".
   - The "%d of %d" count also matches on `free`, so "free ride 2 of 2" works for repeated free blocks.
   All the new strings get French rows ("sortie libre").
4. **One free ride colour, `WorkoutGraph.FREE_COLOUR`.** A muted blue-grey (`UI.C.muted` at 0.55 alpha over the panel), so it reads as "no target" beside the zone colours. Grey #8a8f98 is recovery and is too close. `zone_colour` stays pure. A new `block_colour(block)` returns `FREE_COLOUR` for a free block and the zone colour otherwise. The graph's `_draw` and the workouts screen's block dots use `block_colour`.
5. **No status chip; ERG switch locked.** `_on_feel` shows only for short sprints, not free blocks. Each frame, `ride_screen` sets `_erg.disabled` while the current block is free and shows the switch as `_player.erg and not free` through `set_pressed_no_signal`. `WorkoutPlayer.erg` (the rider's choice) never changes, so the next block follows it again. The power tile's "Ride by effort" subline stays for both.
7. **Wave.** In `WorkoutGraph._draw`, a free block's top edge is `50 % + 10 % · sin(2π · x / 40 px)`, sampled every 2 px, filled in `FREE_COLOUR`. The wavelength is in pixels, so mini charts and the ride chart show the same ripple.
6. **Bundled template "Free Ride + Sweet Spot"** (`free-ride-sweet-spot`, goal Sweet Spot):
   - 10 min warm-up ramp from 50 % to 75 %;
   - free ride of `free_min` minutes (default 20, from 10 to 60, step 5);
   - `sets` × (10 min at `pct`, 5 min at 55 %), with `sets` 2 (from 1 to 4) and `pct` 90 (from 85 to 94). These are Sweet Spot 3x12's parameter names, so their labels ("Sets", "Intensity (% FTP)") and French rows are reused;
   - 5 min cool-down from 75 % to 50 %.
   Its name and parameter labels get French rows.

## Risks / Trade-offs

- [The 50 % stand-in is a guess at how hard the rider rides] → The import already uses it, so the library and imports agree. The block list says "free ride", so the rider doesn't read 50 % as a target.
- [Saved variants of other templates] → They are unaffected: only templates that declare `free` change.
- [Grade readout absent during a free block] → This is deliberate (see proposal, Non-goal). It can be revisited if riders ask for it.
