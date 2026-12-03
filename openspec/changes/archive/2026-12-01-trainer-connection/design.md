# Design

## Context

`app-foundation` gave us the `Profile` and `Recorder` autoloads and a `KeyboardSource` that pushes values into the recorder. See proposal.md for motivation and the specs for behavior. Only the web backend exists in this change; `desktop-bluetooth` and `android-platform` add native backends behind the same interface.

## Goals / Non-Goals

**Goals:**
- Protocol code (FTMS, Cycling Power, Heart Rate) written once in GDScript and unit-tested with byte vectors.
- A backend interface small enough that a native backend is a thin byte pipe.

**Non-Goals:**
- Tacx FE-C over BLE, Wahoo legacy, ANT+.
- Reading trainer feature/range characteristics. We send commands and handle rejections.

## Decisions

### Layers
```
 Trainer (autoload TrainerService)  <- ride screen, workouts, free ride
   | power/cadence/speed/hr, set_erg / set_level / set_simulation
   +-- SimulatedTrainer (keyboard)          no bytes
   +-- BleDevice (one per paired device)    decodes/encodes with BleProtocol
         | raw bytes
         +-- BleBackend (interface)
               +-- WebBleBackend (JavaScriptBridge -> navigator.bluetooth)
               +-- (desktop / android backends in later changes)
```
- `BleBackend` is a Node with signals `device_found(id, name)`, `connected(id, services)`, `disconnected(id)`, `notified(id, characteristic, bytes)`, `failed(id, message)` and methods `scan(kind)`, `connect_device(id)`, `subscribe(id, service, characteristic)`, `write(id, service, characteristic, bytes)`, `disconnect_device(id)`. UUIDs are 16-bit hex strings like `"2ad2"`.
- On the web, `scan(kind)` opens the browser's device chooser (Web Bluetooth has no free scan), which needs a recent user gesture. The call comes from a button press handled in the same or next frame, which is within Chrome's activation window.
- `BleProtocol` holds the static parse/encode functions. `KeyboardSource` becomes `SimulatedTrainer` (same file history, same flat-road model).

### Data flow to the recorder
`TrainerService` merges values from the trainer and the heart rate device and pushes them to `Recorder.set_values` each frame. When the source has no speed (power meter, or trainer not reporting speed), speed comes from the flat-road model with the profile's rider plus bike weight. A disconnect sets power/cadence/speed (or hr) to null, so samples record them as absent.

### ERG ramp
`TrainerService` remembers when cadence went from <20 rpm to ≥20 rpm and scales the target by `0.5 + 0.5 * min(t / 6 s, 1)`. Re-sent at most every 0.5 s while the ramp runs.

### Resistance level encoding
FTMS "Set Target Resistance Level" takes a UINT8 with 0.1 resolution in FTMS 1.0. We send `percent` directly (0–100 → 0.0–10.0 units), which covers the range most trainers advertise. Validated only against the spec, not hardware (see risks).

### Simulation parameters
Op code 0x11: wind sint16 (0.001 m/s), grade sint16 (0.01 %), Crr uint8 (0.0001), Cw uint8 (0.01 kg/m). Defaults Crr 0.004, Cw 0.51. Grade difficulty is stored in `user://settings.json` with other non-profile settings.

### Remembered devices
`user://devices.json` keeps `{trainer: {id, name}, hr: {id, name}}`. On the web the id isn't reusable without the chooser, so Reconnect reopens it.

### Tests
- Unit tests: parsing FTMS/CP/HR byte vectors, encoding control commands, ramp, grade scaling, CP cadence from crank deltas.
- Web integration in Chromium: Playwright injects a fake `navigator.bluetooth` that serves an FTMS device, then checks that pairing works, live values change and control-point writes have the expected bytes. Real hardware rides need a person, so they are out of the automated run.

## Risks / Trade-offs

- [Only tested against a fake device] → Byte layouts come from the Bluetooth SIG FTMS/CPS/HRS specs. The first ride on real hardware must be done by a person.
- [Resistance level scaling differs between trainers] → Isolated in one encode function. Easy to change once a trainer's supported range is read (later change).
- [User activation can expire if the chooser opens too late] → `scan()` is called directly from the button handler.
