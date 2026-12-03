# Proposal

## Why

The HUD design critique of 2 December 2026 (`.impeccable/critique/2026-12-02T16-37-13Z__scenes-ride-screen-gd.md`, 27/40) found two layout problems in large windows:

- **Route rides stack three cards over the road.** The route banner, the climb card and the area name card take up about 30 % of the screen height in the middle of the screen. The rider's head is under the climb card.
- **The top row is spent on the wrong things.**
  - The first spot the eye reads, top-left, holds buttons.
  - A trainer card repeats the "Your effort" row.
  - The metrics bar moves left or right depending on whether that card fits.
  - Back is indented by the hidden Finish's gap.

The 3D road is what makes the ride feel like riding, and power is what the rider reads. The layout should put both first.

## What Changes

- **The climb merges into the route banner.**
  - On a route climb, the banner shows the climb line ("3.58 km to the top · 156 m to climb · 4:12") and swaps the whole-route profile for the climb profile coloured by grade.
  - The separate climb card goes, in every window size. Small windows already swap the profile.
  - The summit and sprint cards stay as they are; they are short-lived.
- **BREAKING (behaviour): the area name is no longer shown.** The "Fields / Forest / Vineyards / Mountains" card, and the message-line note shown in small windows, are both removed. The areas themselves (scenery, transitions) are unchanged.
- **The metrics bar is alone at the top and always centred.**
- **One action card sits at the bottom-left in large windows.**
  - It holds the ride controls (Pause/Resume, Lap, Finish, Back, Reconnect), the adjustment rows (time of day, Your effort, Skip / +1 min, ERG, the −/+ pair) and Camera, Settings and "?".
  - It still fades out after 4 s without input.
  - Small windows (under 900×560 logical) keep their floating controls and the "More" card, unchanged.
- **The trainer card goes.**
  - The trainer's name and status ("Not connected", or its kind) become a muted line at the top of the action card.
  - The Up/Down keycaps and the effort hint move onto the "Your effort" row.
- **Back is no longer indented before the ride starts.** The gap that keeps Finish away from Lap hides whenever Finish is hidden.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ride-hud`:
  - The control card moves to a bottom-left action card that also holds Camera, Settings and "?".
  - The metrics bar is centred alone at the top.
  - The trainer status moves into the action card.
  - The route banner absorbs the climb.
  - The "Controls hide while riding" wording follows the merged card.
- `route-climbs`: the climb card requirement becomes the route banner's climb mode.
- `route-areas`: the "Area name on entry" requirement is removed.

## Impact

- **`scenes/ride_screen.gd`:**
  - `_build_controls` and `_build_metrics`
  - the `_info` card
  - the climb card, `show_climb` and `show_area`
  - `_relayout`, `_fit` and `_update_buttons`
- **`scenes/free_ride_world.gd:219`:** drop the `show_area` call.
- **`scripts/hud_format.gd`:** `area_name`, and its test in `tests/test_layout.gd`.
- **`tests/hud_fit_check.gd`:** drop the area-name case. Add a check that the centre column stays short on a route climb.
- **`assets/i18n/strings.csv`:** the area-name rows can go.
- **Checks:** `just test`, plus HUD screenshots at 1280×720 and 593×356 in free ride, route and workout.
- **Out of scope:**
  - covering of the workout banner in small windows
  - the interval countdown
  - the empty power strip at the start of a free ride
