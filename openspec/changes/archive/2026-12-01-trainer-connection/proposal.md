# Proposal

## Why

Without a trainer the app can only be ridden with the keyboard. Riders need their smart trainer, power meter and heart rate strap connected so real power is recorded and the app can set the resistance. Both workouts (ERG) and free ride (simulation) depend on this.

## What Changes

- A single trainer service used by the rest of the app: connect/disconnect, live power/cadence/speed/heart rate pushed to the recorder, and control commands.
- Protocol parsing done once, independent of platform: FTMS (Indoor Bike Data, Fitness Machine Control Point), Cycling Power, and Heart Rate. Platform backends only exchange raw Bluetooth bytes.
- Control modes: ERG (target watts with ramp-up from standstill), resistance level, and simulation (grade, wind, rolling resistance) with a grade difficulty setting (default 50%).
- Web backend through Web Bluetooth (Chrome/Edge). On browsers without Bluetooth, the app says so and offers the simulated trainer.
- The keyboard source from `app-foundation` becomes the simulated trainer backend, with the same interface as a real device. It's used for development, demos and riding without hardware.
- Devices screen: scan, pair, show connection state and capabilities (controllable vs power only), remember the last device.
- Out of scope: Tacx FE-C over BLE and Wahoo legacy protocols (possible later change), ANT+, desktop and Android backends (`desktop-bluetooth`, `android-platform`).

## Capabilities

### New Capabilities
- `trainer-connection`: discovering, pairing and keeping connections to trainers, power meters and heart rate straps, the simulated trainer, and the live data they provide.
- `trainer-control`: the control modes sent to a controllable trainer (ERG, resistance level, simulation), their limits and the grade difficulty setting.

### Modified Capabilities
- None.

## Dependencies

- **Depends on:** `app-foundation` (recorder input, profile weight for simulation, ride screen).
- **Unlocks:** `structured-workouts`, `free-ride`, `desktop-bluetooth`, `android-platform`.

## Impact

- New GDScript protocol layer and a JavaScript bridge for Web Bluetooth in the web export (needs HTTPS or localhost, and a user gesture to pair).
- The ride screen switches from the keyboard source to the trainer service.
- Needs at least one real FTMS trainer for validation (Wahoo KICKR CORE-class or similar).
