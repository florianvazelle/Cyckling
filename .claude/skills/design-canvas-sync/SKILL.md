---
name: design-canvas-sync
description: Sync the "Trainer Ride HUD" design canvas (claude.ai artifact AZTQbxa6EEywNtUo7ggXgi, Figma-style mockups of every Roulibrr screen) with the app after UI changes, or retake its reference screenshots. Use whenever the user says "sync the mockups / figma / canvas / screenshots", or asks to update the canvas after changing a screen. Also the fastest way to capture any app STATE (modal open, ride riding/paused/workout, Settings over the HUD, report, a Profile or Devices tab) as a PNG. Scripts exist; don't rebuild them.
---

# Design canvas sync

The canvas has four pages: **App screens** (23 mockups), **Screenshots** (one real capture per mockup, same grid spot),
**Components** (`Ui*.dc.html`, imported by every screen with `<dc-import>`), **Proposals** (`Debug.dc.html`, not the app).
All artboards come from one generator, so they stay consistent: edit `scripts/gen.py`, regenerate, publish only what changed.

## 1. Capture app states

`scripts/probe.tscn` builds one state, picked by `PROBE`; plain screens go through the menu-screenshots capture directly.

```bash
C=.claude/skills/menu-screenshots/scripts/capture.gd
P=$PWD/.claude/skills/design-canvas-sync/scripts/probe.tscn
PROBE=ride_climb timeout 120 godot --disable-vsync -s $C -- $P 1280 720 en out.png 420
timeout 90 godot --disable-vsync -s $C -- devices_screen 1280 720 en out.png 90
CALL=_new_rider timeout 90 godot --disable-vsync -s $C -- profile_picker 1280 720 en out.png 60
```

- PROBE values: `main main_demo main_recovery ride_before ride_climb ride_flat ride_workout ride_paused ride_settings
  ride_keys report report_discard profile_sound profile_graphics profile_delete devices_picker devices_riding
  history_delete world_bg` (`world_bg` = the world without HUD, rider pedalling: the menu picture source).
- Frames: rides 420 (needs samples), paused 320, other ride/devices states 90, menus 60.
- Rides record into `user://tests/probe` and modals have no-op buttons, so the rider's data is never touched.
- `main*` sets `main_menu.gd._asked`: with 2+ riders Home otherwise jumps to Who's riding? and the shot is blank grey.
- `report*` uses a synthetic 45 min ride: older saved rides lack `summary.np` and the report errors on them.
- Plain screens: profile_picker profile_screen devices_screen workouts_screen routes_screen history_screen
  supported_trainers credits.

## 2. Upload pictures to the canvas

`Artifact publish` with `url` = the canvas, `asset: true`, `file_paths` (25 per call). Each result gives a
`/_blob/<id>`. Put the ids in `gen.py`: `SHOTS` (reference screenshots), `BLOB` (`home` = menu picture,
`world` = ride backdrop, key images).

## 3. Regenerate and publish only the changed files

```bash
G=<scratchpad>/canvas; cp -r $G/project $G/prev 2>/dev/null
python3 .claude/skills/design-canvas-sync/scripts/gen.py $G   # writes $G/project/*.dc.html
for f in $G/project/*.dc.html; do cmp -s $f $G/prev/$(basename $f) || echo "changed $f"; done
```

- No previous copy? `read` the live files you will replace (paths) and diff them first: a person may have edited
  an artboard on the canvas; keep their edits.
- Check before publishing: every script parses (`node -e 'new Function("DCLogic", <script text>)'`) and tags balance.
  A JS string with single quotes must not contain `'Barlow Condensed'` (the `D` font constant): use double quotes.
- Publish: `url`, `root` = $G, `file_path` = one changed file, `files` = the others by `project/<name>`.
  Send `project/canvas.json` only when adding, moving or resizing a frame, after reading the live index again.
- Never render or open the canvas to check it unless the user asks (the canvas type forbids it).

## Gotchas

- `dc-import` props are kebab-case attributes (`main-href` → `mainHref`, `on-tab="{{pickTab}}"`); band tabs use
  `UiTitleBand tabs="A|B" tab=2`. Each artboard keeps its own state, so tab switching lives in the screen's logic.
- Generator strings in raw `r'''…'''` blocks keep `\'\'\'` literally: write plain `'''` there.
- No PIL or ImageMagick here: convert PNG to JPEG with
  `godot --headless -s .claude/skills/design-canvas-sync/scripts/to_jpg.gd -- <src dir> <dst dir> name:out ...`.
- `REAL_TRAINER=1` with a ride PROBE swaps the simulated trainer for `scripts/fake_trainer.gd`, a connected smart
  trainer: the HUD drops the Your effort row. Use it for the committed README and store screenshots.
