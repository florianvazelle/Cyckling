# Design

## Context

The repository is an empty Godot 4.7 project set to the GL Compatibility renderer, which suits web and Android. There is no code yet. See proposal.md for motivation and the specs for the behavior required. Web is the first target, so every choice must work in a single-threaded web export where `user://` lives in IndexedDB.

## Goals / Non-Goals

**Goals:**
- One place that owns the profile and one that owns the current recording, reachable from any scene.
- A storage layout that keeps working when rides get long (3+ hours) and the history grows.
- A FIT encoder small enough to read and fix, with no third-party library.

**Non-Goals:**
- No data source abstraction beyond what the recorder needs (that is change 2's `TrainerService`).
- No polished UI. Screens are plain Control layouts that later design work replaces.
- No GPX export, no Android file delivery, no sync or backup.

## Decisions

### Autoload singletons for profile and recorder
`Profile` and `Recorder` are autoloads. Every later feature (workout player, free ride physics, export) reads FTP/weight and pushes samples, so a global is the simplest way to share them. Alternative considered: passing references through scenes. That adds wiring with no benefit for a single-player app.

### Recorder input is a push of latest values
Any source calls `Recorder.set_values({power, cadence, speed, hr, ...})` whenever it has new data. The recorder samples the latest values once per second from its own timer. This makes the 4 Hz source case (spec) trivial and keeps the recorder independent of trainers. Distance is integrated by the recorder from speed so every source gets it for free.

### Temporary keyboard source on the ride screen
To ride end to end in this change, the minimal ride screen has a keyboard source (up/down = ±10 W, cadence fixed at 90 rpm, speed from a flat-road power model). Change 2 turns this same code into the simulated trainer backend instead of throwing it away.

### Storage layout
```
user://profile.json              profile, metric values
user://rides/index.json          [{id, start, duration, distance, avg_power, tss}]
user://rides/<id>.json           summary + laps + samples (columnar arrays)
user://rides/current.jsonl       ride in progress, one sample per line
```
- Columnar arrays (`"power": [..], "hr": [..]` with `null` for absent) keep a 3-hour ride around 0.5 MB of JSON, readable for debugging. Alternative: `store_var` binary. It's smaller but opaque, and size is not a problem yet.
- `index.json` lets the history screen load without opening every ride.
- `current.jsonl` is append-only and flushed every 10 s. On launch, if it exists, the recovery prompt appears (spec: recording survives interruption). Finishing or discarding the ride deletes it.
- Corrupt profile: `JSON.parse` failure → defaults + message (spec). Corrupt ride file → the ride is listed as unreadable and can only be deleted.

### Metrics
NP = 4th root of the mean of (30-sample rolling average power)^4, computed over moving samples. IF = NP / FTP. TSS = (seconds × NP × IF) / (FTP × 3600) × 100. The FTP is copied into the ride at start so later profile edits don't change old rides.

### FIT encoder in GDScript
Write messages with `StreamPeerBuffer` (little-endian): header (14 bytes, with header CRC), then definition + data messages for `file_id` (type activity), `device_info`, `event` (timer start/stop for pauses), `record` per sample, `lap` per lap, `session` (sport cycling, sub_sport virtual_activity), `activity`, then the FIT CRC-16 over the file. Timestamps use the FIT epoch (1989-12-31 00:00 UTC). Absent values use the FIT invalid value for each type, which is how "no heart rate, not zeros" is met. Position uses semicircles (degrees × 2^31 / 180). Alternative considered: porting a JS FIT encoder through `JavaScriptBridge`. Rejected because it only works on web.

### File delivery
- Web: `JavaScriptBridge.download_buffer(bytes, name, "application/vnd.ant.fit")`.
- Desktop: `DisplayServer.file_dialog_show` (native dialog), then `FileAccess` write. Cancel = no-op.
- Android: not handled in this change. The export button is hidden there.

### Tests
A headless test script (`godot --headless -s tests/run_tests.gd`) with plain asserts covers metrics (steady 200 W hour = TSS 100), pause handling, lap splitting, FIT CRC and a byte-level check of the header. No test framework dependency. FIT validity is checked by decoding a sample file with the Garmin FIT SDK's FitCSVTool. That's a manual step listed in tasks.

## Risks / Trade-offs

- [Web IndexedDB sync is asynchronous, so a tab closed right after a write may lose it] → Write `current.jsonl` every 10 s, accept losing up to 10 s, and verify on Chrome that a reload restores the profile and history.
- [Browser may evict IndexedDB under storage pressure] → Request persistent storage (`navigator.storage.persist()`) at startup on web. Losing data is still possible. Export is the backup.
- [Hand-written FIT encoder produces files some platforms reject] → Validate with FitCSVTool and do one manual upload each to Strava and intervals.icu before closing the change.
- [Long rides held in memory] → 3 h × 8 arrays × 10 800 values is small. Revisit only if rides over 6 h become common.

## Open Questions

- Exact default visual layout of the screens. Deferred to a later UI/design pass, it doesn't change behavior.
