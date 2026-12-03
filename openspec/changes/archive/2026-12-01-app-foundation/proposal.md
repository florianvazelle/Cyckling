# Proposal

## Why

The app is a fully offline indoor cycling trainer (web first, then desktop, then Android) with no accounts. Every later feature (trainer connection, structured workouts, GPX free ride) depends on three things: a local rider profile, a way to record a ride, and a way to get that ride out of the app as a standard file. This change builds those three before any trainer or 3D work starts.

## What Changes

- Add a local rider profile (weight, FTP, max HR, bike weight, units) stored on the device and editable from a settings screen. Nothing leaves the device.
- Add a ride recorder that takes one sample per second (power, cadence, speed, heart rate, optional position and altitude), handles pause/resume and laps, and computes summary metrics (duration, distance, average/max power, NP, IF, TSS).
- Save finished rides locally and list them in a ride history, with delete.
- Export a saved ride as a `.fit` activity file (virtual cycling activity) that Strava, Garmin Connect and intervals.icu accept. On the web the file is downloaded; on desktop it is written through a save dialog.
- Add a minimal app shell (main menu, profile, history) that later changes extend.
- Out of scope: trainer connection (`trainer-connection`), workouts (`structured-workouts`), free ride and GPX export (`free-ride`), Android file sharing (`android-platform`), audio (`audio-music`).

## Capabilities

### New Capabilities
- `rider-profile`: the single local rider profile, its fields, validation, defaults and persistence.
- `ride-recording`: recording one-second samples during a ride, pause/resume, laps, summary metrics, and the local ride history.
- `activity-export`: turning a saved ride into a standard activity file (`.fit` now, `.gpx` in a later change) and handing it to the user on each platform.

### Modified Capabilities
- None.

## Dependencies

- **Depends on:** nothing. This is the root of the roadmap.
- **Unlocks:** `trainer-connection` (directly), and everything else through it.

Roadmap (arrow = "must be done before"). Each change's proposal repeats its own edges:

```
                        app-foundation
                              |
                              v
                      trainer-connection
        +-------------+-------+--------+-------------------+
        |             |                |                   |
        v             v                v                   v
  structured-     free-ride    desktop-bluetooth    android-platform
   workouts           |
        |             |
        +------+------+
               v
          audio-music

  Direct edges not drawn (already implied through trainer-connection):
    app-foundation --> structured-workouts, free-ride, android-platform
```

| Change | Depends on | Can run in parallel with |
|---|---|---|
| `app-foundation` | - | - |
| `trainer-connection` | `app-foundation` | - |
| `structured-workouts` | `app-foundation`, `trainer-connection` | `free-ride`, `desktop-bluetooth`, `android-platform` |
| `free-ride` | `app-foundation`, `trainer-connection` | `structured-workouts`, `desktop-bluetooth`, `android-platform` |
| `desktop-bluetooth` | `trainer-connection` | `structured-workouts`, `free-ride`, `android-platform` |
| `android-platform` | `app-foundation`, `trainer-connection` | `structured-workouts`, `free-ride`, `desktop-bluetooth` |
| `audio-music` | `structured-workouts`, `free-ride` | `desktop-bluetooth`, `android-platform` |

Archive order rule: a change that lists a capability under "Modified Capabilities" needs the change that creates that capability archived first.

## Impact

- New Godot scenes and scripts under the existing project (Godot 4.7, GL Compatibility).
- Local storage under `user://` (IndexedDB on the web export).
- A FIT binary encoder written in GDScript; no new runtime dependencies.
- Web export uses `JavaScriptBridge.download_buffer` for file delivery.
