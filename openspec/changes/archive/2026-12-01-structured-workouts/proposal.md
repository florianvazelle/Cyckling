# Proposal

## Why

Structured training (intervals, "fractionné", sweet spot, threshold) is the main reason people ride indoors. Riders want ready-made sessions, and they also want to adjust them to the time and effort they have that day, instead of browsing a long fixed list.

## What Changes

- A workout library built from parameterized templates instead of fixed workouts. Example: "Fractionné 30/30" with parameters for reps, work and rest duration, work and rest intensity (% FTP), warm-up and cool-down.
- About 15 bundled templates across goals: Endurance, Tempo/Sweet Spot, Threshold, VO2max, Sprint, Climbing, Recovery, plus an FTP ramp test.
- Live recalculation of duration, intensity factor and TSS while parameters change. Targets are shown in watts from the profile FTP.
- Filters on duration range, goal, effort level (IF) and TSS, plus search by name. Sort by shortest, longest, hardest or highest TSS. Favourites and saved custom variants stored locally.
- Workout player: drives the trainer in ERG per block, releases ERG for efforts under 40 s ("on feel"), shows current/next block, time left, target vs actual power, and a workout profile graph. Skip block, pause, extend, and intensity offset (±%) during the ride.
- Each block is recorded as a lap, so the FIT export shows the intervals.
- Out of scope: importing .zwo/.erg/.mrc files (possible later change), training plans or calendars.

## Capabilities

### New Capabilities
- `workout-library`: workout templates, their parameters, computed duration/IF/TSS, filters, sorting, favourites and saved variants.
- `workout-player`: running a workout on the trainer: ERG targets per block, on-feel short efforts, in-ride adjustments, and lap recording.

### Modified Capabilities
- None.

## Dependencies

- **Depends on:** `app-foundation` (profile FTP, recorder laps), `trainer-connection` (ERG control, simulated trainer for testing).
- **Unlocks:** `audio-music` (interval cues hook into the player).
- **Independent of:** `free-ride`. The two can be built in either order or in parallel.

## Impact

- New workout data files bundled with the app, new library and player screens.
- No new runtime dependencies.
