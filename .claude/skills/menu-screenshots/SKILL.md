---
name: menu-screenshots
description: Capture any menu screen, modal or scratch UI scene (main menu, workouts, routes, history, profile, devices, ride report…) as a PNG at an exact window size and language, with LayoutCheck problems printed. Use whenever UI work on a 2D screen needs a visual check, an 800×480 fit check or a French check. A script exists; don't write a new one. For the 3D world or the ride HUD over it, use world-screenshots.
---

# Menu screenshots

Hyprland tiles every window, so `--resolution` and `window_set_size` are ignored. The script renders the screen in an offscreen `SubViewport` at the logical size a real window gets (an 800×480 window is 593×356, because small windows are scaled by `UI.SMALL_WINDOW_SCALE`).

```bash
godot --disable-vsync -s .claude/skills/menu-screenshots/scripts/capture.gd -- <scene|/abs/path.tscn> <w> <h> <en|fr> <out.png> [frames=40]
```
- `<scene>` is a name under `res://scenes/` (`workouts_screen`), or an absolute `.tscn` path for a scratch scene. Keep scratch scenes in the scratchpad, never in the project.
- It prints `LAYOUT …` for overlapping, off-window or smaller-than-44-px controls. Controls under an open modal show up as overlaps, which is expected.
- Check both `1280 720` and `800 480`, in `en` and `fr`. French is longer and overflows first.
- Always pass `--disable-vsync`. Without it a run can hang when its window lands on a hidden workspace. Wrap the command in `timeout 60`.
- The language is set after the autoloads start, because the profile's language setting would otherwise override it.

For an app *state* rather than a screen (a modal open, the ride HUD riding, paused or in a workout, a Profile or Devices tab, the ride report), use the probe in the `design-canvas-sync` skill: `PROBE=<state>`.

Environment switches:
- `CALL=_demo_card` calls that method on the screen first, for example to open a modal.
- `SCROLL=1` scrolls every list to the bottom.
- `FOCUS=<n>` focuses the nth button, to see the focus ring.

A scratch scene is a 12-line `.tscn` whose root `Control` (anchors full rect) points its `script` at an absolute `.gd` path. Use one for screens that need data, such as `RideReport.pending`.
- Your saved rides can be older files missing fields like `summary.np`. Build a synthetic ride instead:
  `RideRecorder.new_ride(start, ftp)` + `RideRecorder.append_sample(...)` + `RideMetrics.finalize(ride)`.
- To read a capture, open the PNG with Read. ImageMagick isn't installed; for a contact sheet, use `world-screenshots/scripts/sheet.py`.
- Screens that open the devices screen start a real Bluetooth search, which is harmless.
- A capture shows your profile's real state (for example the unfinished-ride recovery modal). Never press anything that writes data.
