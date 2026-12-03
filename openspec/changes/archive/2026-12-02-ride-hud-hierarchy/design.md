# Design

## Context

The ride HUD is built in code in `scenes/ride_screen.gd` from the helpers in `scenes/ui.gd` (`UI.card`, `UI.metric`, `UI.button`). It sits over the 3D world in a free ride. The layout today is one `VBoxContainer`: a top row (controls card, metrics card, info card), a banner row, a climb/summit row, a spacer, a bottom row (lap card, Camera, "?", message) and the chart strip. `_fit()` switches to compact using `UI.is_compact`, which goes compact on width < 900 **or** height < 560. Harder/easier is decided in two places that disagree: `RideKeys.apply` (gears → simulated effort → HUD) and `ride_screen._on_control` (gears → workout → ERG → simulated). HUD buttons are `FOCUS_NONE`, so Space never presses a focused button. See proposal.md for the motivation. `free-ride-sprints` added sprint text to `hud_format.gd` and sprint cards to the climb row just before this change.

## Goals / Non-Goals

**Goals:**
- Make every change inside the existing builders and containers, with no new scene files and no new autoload.
- Have exactly one function decide what harder/easier changes, used by keys, the controller and the pair's label.

**Non-Goals:**
- Restyling the cards, colours or panel opacity. The `app-theme` palette stays as it is.
- Changing `UI.is_compact` for other screens. Only the HUD's focal rule changes.
- Animating anything beyond the controls' fade and the Finish fill.

## Decisions

**1. Focal rule uses width only, and only in the HUD.** `_fit()` keeps `UI.is_compact` for hiding the info card and shortening the chart. Power uses `FocalLabel` when `size.x >= UI.COMPACT_WIDTH`, otherwise `MetricLabel`. *Alternative:* change `is_compact` itself. That was rejected because the compact thresholds are tested and other screens rely on them.

**2. Time and distance use a new `HudLineLabel` variation** (20 px, text colour) in `UI.theme()`. This is the "theme first" step; nothing else in the theme changes. *Alternative:* reuse `SectionLabel` (20 px). That was rejected because a semantic name lets the HUD line change later without touching section titles.

**3. Unit on the baseline.** `UI.metric` places the value and unit in an `HBoxContainer` with `SIZE_SHRINK_END`. That aligns the bottoms of the label boxes, not the text baselines, so a 13 px unit next to a 64 px number sits low. The fix is to offset the unit by the descent difference: `value_font.get_descent(size) - unit_font.get_descent(unit_size)`, applied as a bottom margin on the unit label and recomputed when the variation changes in `_fit()`. *Alternative:* a `RichTextLabel` with both sizes. That was rejected because it loses tabular-figure control and costs more each frame.

**4. Target beside power** is a second `MetricLabel`-size label "/ 180 W" in the power value row, using the muted colour. Its visibility follows `_player` (a workout with a watt target) and is hidden on feel. The banner no longer needs to carry the target for a quick glance, but keeps it as text for the record.

**5. Heart rate tile visibility:** hidden at `_ready`, and shown the first time `v.hr` is non-null. It never hides again during the ride, because a strap that drops for a few seconds shouldn't make the layout jump.

**6. One harder/easier rule.** A new static function returns what harder/easier should change now: `RideKeys.target(service, in_workout) -> String`, one of `"gear"`, `"effort"`, `"intensity"`, `"erg"`, `"level"` or `""`. The order is gears → simulated effort → workout intensity → ERG/level. That is the existing keys order from the `ride-keys` spec, extended to the controller. `RideKeys.apply` and `_on_control` both dispatch on it. `HudFormat.adjust_label(kind, ...)` gives "Gear 12/24", "Intensity +5 %", "ERG 180 W" or "Level 30 %". The trainer-side pair's label shows the trainer-side kind, which is the result with "effort" skipped, because effort has its own "Your effort" pair. *Alternative:* the controller keeps its own order. That was rejected because the critique's issue was exactly that the same press did different things.

**7. Auto-hide** lives in `ride_screen.gd`:
- The controls card and a new bottom-row group holding Camera and "?" are the hideable set, faded with a `Tween` on `modulate.a` (0.2 s) and then set to `visible = false`, so hidden buttons can't be clicked and `LayoutCheck` ignores them.
- A 4 s countdown is reset in `_input` by `InputEventMouseMotion`, `InputEventScreenTouch`, `InputEventMouseButton` and any `RideKeys.action_for` hit, and in `_on_control`.
- The timer only runs while `Recorder.state == RECORDING` and no overlay card is open. `_update_buttons` (on `state_changed`) shows the controls when idle or paused.
- The tap that reveals is swallowed (`set_input_as_handled`) only when the controls were hidden. This stops a tap from both revealing and pressing a control in the same place.

*Alternative:* hide only the adjustment rows and keep Pause/Lap. That was rejected because the user chose to hide everything while idle, and the new Space/L keys and the reveal tap cover it.

**8. Finish hold** is implemented on the existing `Button`:
- `button_down` starts a 1 s timer and a `Tween` on a child `ColorRect` fill (accent at 35 % alpha) that grows from the left. `button_up` before the timer ends cancels both and calls `flash("Hold to finish")`.
- The button's `pressed` signal no longer calls `finish_ride`. `finish_ride(note)` stays public and unchanged for workout completion, the ramp test and the demo.
- Finish moves to the end of the button row after a 24 px spacer.

*Alternative:* a confirm dialog. That was rejected because it costs a second, precise tap while out of breath, and modal dialogs over the 3D world have no existing style in the HUD.

**9. Banner split.** `HudFormat.workout_banner` returns `{now, next}`:
- `now` is "Sweet spot 1 of 2 · 9:58 left · target 180 W" (or "on feel").
- `next` is "Next: 5:00 easy at 138 W", or "Last block".

The banner card gets a second `MutedLabel` for `next`, hidden when empty. For routes, `free_ride_world._update_route_panel` passes the text without "left" and the grade separately: `update_route(text, distance, grade)`. The HUD shows the grade in a `MetricLabel` on the left of the profile row.

## Risks / Trade-offs

- **`free-ride-sprints` (now archived) changed the same files**, `hud_format.gd` and the climb row of `ride_screen.gd`. → Re-read both before editing. The banner split touches only `workout_banner`, and the sprint card sits in the climb row, which this change leaves as it is.
- **Changing the `workout_banner` return type breaks `tests/test_layout.gd::test_banner_text`.** → Update that test in the same task. `grep` for other callers first (`ride_screen.gd` only today).
- **Hidden controls on touch can feel like a missing UI the first time.** → They stay shown until the first pedal stroke and while paused, so the rider sees them before they fade. Tapping anywhere brings them back.
- **The focal power on 800–900 px wide windows** falls back to metric size, as it does today. Nothing gets worse there.
- **Swallowing the reveal tap** means a rider who taps Lap while the controls are hidden needs two taps. → Accepted, since L is the fast path. The trade-off is in favour of never pressing Finish or Lap by accident.
