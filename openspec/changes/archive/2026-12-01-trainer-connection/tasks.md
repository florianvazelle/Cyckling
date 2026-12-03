# Tasks

## 1. Protocol layer

- [x] 1.1 Implement `BleProtocol` parsing (FTMS Indoor Bike Data, Cycling Power Measurement with crank cadence, Heart Rate 8/16-bit) and encoding (request control, start, target power, resistance level, simulation); verify with unit tests on byte vectors, including 32.40 km/h / 90 rpm / 250 W and 2 crank revs over 1.333 s = 90 rpm
- [x] 1.2 Implement grade scaling (difficulty, clamp -10..20 %) and the ERG standstill ramp; verify with unit tests for 8 % → 4 %, 30 % → 20 %, and 100 W at ramp start → 200 W after 6 s

## 2. Trainer service

- [x] 2.1 Turn `KeyboardSource` into `SimulatedTrainer` with ERG support; verify with a unit test that 20 Up presses give 200 W and ERG reports the target
- [x] 2.2 Implement `BleBackend` interface, `BleDevice` and the `TrainerService` autoload (device kinds, state, push to recorder, flat-road speed fallback, disconnect → absent values, control rejection message, remembered devices, grade difficulty setting); verify with unit tests using a fake backend: FTMS pairing, power-only pairing, disconnect during recording, rejected control
- [x] 2.3 Implement `WebBleBackend` over JavaScriptBridge, with Bluetooth availability detection; verify the web build exports and loads

## 3. Screens

- [x] 3.1 Add the devices screen (connect trainer, connect heart rate, simulated trainer, state, kind, last device with Reconnect, no-Bluetooth message, grade difficulty) and switch the ride screen to the trainer service with ERG/level controls; verify all screens load without script errors
- [x] 3.2 Web integration in Chromium with a fake `navigator.bluetooth` FTMS device: pair, see live power, set ERG and check the control-point bytes; and with no `navigator.bluetooth`, check the no-Bluetooth message; verify by Playwright run output and screenshots

## Workflow follow-up

- Riding a real trainer needs a person and hardware, so it is left out of the automated run.
- Sync specs and archive after the tasks pass.
