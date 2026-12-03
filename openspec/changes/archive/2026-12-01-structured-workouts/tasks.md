# Tasks

## 1. Library

- [x] 1.1 Implement `WorkoutLibrary` expand (expressions, repeat, ramps, clamped params) and metrics (duration, IF, TSS, effort level); verify with unit tests for Fractionné 30/30 with 12 reps at 125 %, the steady hour = IF 1.00 / TSS 100, and clamping above max
- [x] 1.2 Write `data/workouts.json` with at least 12 templates across the goals plus a ramp test; verify with a unit test that every template expands with its defaults and has a positive duration
- [x] 1.3 Implement filters, sorting, favourites and saved variants stored in `user://workouts.json`; verify with unit tests for the ≤ 45 min + hard filter, TSS sort order, and a variant surviving a reload

## 2. Player

- [x] 2.1 Add `Recorder.ticked` and implement `WorkoutPlayer` (ERG per block, ramps, on-feel short efforts, laps per block, skip, extend, offset, completion); verify with unit tests for the block change 100 → 220 W, pause holding the block, the 15 s sprint releasing ERG, offset -10 %, skip starting a lap, and 7 blocks giving 7 laps

## 3. Screens

- [x] 3.1 Build the workouts screen (filters, sort, list with star, details with parameters, live metrics, watts graph, Ride / Save variant) and the ride screen workout panel; verify all screens load without script errors
- [x] 3.2 Drive a short workout end to end on desktop with the simulated trainer (select, adjust, ride, skip, complete, export); verify by script output, screenshots and the exported FIT laps

## Workflow follow-up

- ERG behavior on a real trainer needs a person and hardware, so it is left out of the automated run.
- Sync specs and archive after the tasks pass.
