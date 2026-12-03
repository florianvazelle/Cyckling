# Design

## Context

`trainer-connection` gives `Trainer` (ERG / level / simulation, plus a simulated trainer) and `app-foundation` gives `Recorder` with laps. See proposal.md for motivation and the specs for behavior.

## Goals / Non-Goals

**Goals:**
- Templates are data, not code. Adding a workout means editing one JSON file.
- Library maths (expand, IF, TSS, filters) is pure and unit-tested.

**Non-Goals:**
- .zwo/.erg/.mrc import, training plans, computing FTP from the ramp test.

## Decisions

### Template format: JSON with expressions
`data/workouts.json` holds templates:
```json
{"id": "fractionne-30-30", "name": "Fractionné 30/30", "goal": "VO2max",
 "params": {"reps": {"label": "Repetitions", "default": 10, "min": 4, "max": 30, "step": 1}, ...},
 "blocks": [{"duration": "warmup_min * 60", "from": 50, "to": 75},
            {"repeat": "reps", "blocks": [{"duration": "work_s", "power": "work_pct"},
                                          {"duration": "rest_s", "power": "rest_pct"}]}]}
```
Any number field may be a string evaluated by Godot's `Expression` with the parameters as inputs. That covers "sets × reps", warm-up length and ramps without per-template code. Alternative: one GDScript function per template. Rejected because it's harder to review and to extend.

### Expanded workout
`WorkoutLibrary.expand(template, params)` returns segments `{duration, from, to}` (percent of FTP; steady blocks have from = to). Zero-length blocks are dropped. Metrics come from per-second targets with `RideMetrics.normalized_power`, so workout IF/TSS use the same maths as rides.

### Library storage
`user://workouts.json` keeps `{favorites: [id], variants: [{id, template, name, params}]}`. A library entry is either a template with default params or a variant. Both expand the same way.

### Player
`WorkoutPlayer` is a Node created by the ride screen when a workout is selected (`WorkoutLibrary.selected`). It listens to a new `Recorder.ticked` signal (emitted once per recorded sample), so paused time never advances the workout. Each tick it updates the target:
- on-feel blocks (duration < 40 s and above 100 %) switch `Trainer` to LEVEL mode, other blocks to ERG;
- at each block boundary it calls `Recorder.lap()`;
- skip moves to the next block start, extend adds 60 s to the current block (segments are copied per ride);
- when time passes the last block it emits `completed` and the ride screen finishes the ride.
It talks to a `TrainerService` reference (the autoload at runtime, a local instance in tests).

### Screens
- Workouts screen: filter row (search, goal, effort, duration, max TSS, sort), list rows (name, goal, duration, IF, TSS, star), and a details panel (parameters as SpinBoxes, live duration/IF/TSS, graph with watts, Ride / Save variant / Favourite).
- Ride screen: when a workout is selected, a workout panel (name, current and next block, times, target vs actual, graph with position, skip, extend, offset ±5 %).
- `WorkoutGraph` is a small Control that draws the segments and a position line.

## Risks / Trade-offs

- [Expressions in data could reference unknown names] → `expand` reports the template id and expression on failure, and a test expands every bundled template with its defaults.
- [ERG oscillation at block edges on real trainers] → The target changes once per block (ramp blocks once per second). Real-hardware tuning needs a person.
