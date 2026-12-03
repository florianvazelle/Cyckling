# Proposal

## Why

Zwift Cog bikes and trainers (Zwift Hub One, a single cog with no derailleur) only feel geared when the app shifts for the rider: the rider presses a shifter on a Zwift Click, Ride or Play controller, and the app turns the virtual gear, cadence and road into resistance. Cyckling has neither controllers nor virtual gears, so a Cog rider gets one fixed gear. The TODO's "Controllers (Zwift Click and similar)" item asks for the controller half. BikeControl (open source, formerly SwiftControl) documents the controller protocol, so this can be done offline, with no Zwift account.

## What Changes

- Pair a Zwift Click, Click v2, Ride or Play controller from the devices screen, next to the trainer and heart rate strap, on desktop, Android and the web. The app does the "RideOn" handshake itself and needs no Zwift account or Zwift app.
- Decode the controller's button notifications. The shift buttons shift virtual gears when virtual shifting is in use. The other buttons, and the shift buttons when it is not, act as the HUD's existing − and + controls: ERG target or resistance level, workout intensity, or the simulated trainer's effort.
- Virtual shifting for route rides (simulation mode): 24 virtual gears. The app works out the speed the rider would ride in that gear at the current cadence, and sends the power that speed needs on the current road (grade × difficulty) to the trainer as an ERG target. A setting on the devices screen turns it on (off by default, so trainers with real gears keep the plain grade simulation).
- The HUD shows the current gear during a route ride with virtual shifting, with − and + gear buttons. Page Up and Page Down shift from the keyboard when no controller is paired.
- The desktop (Rust) and Android (Kotlin) Bluetooth layers and the web shim learn the Zwift controller's custom service and characteristic ids, because until now they only handled standard 16-bit ids.
- Out of scope: the Zwift Hub's own proprietary resistance protocol (the Hub is driven over standard FTMS), Click v2 / Ride firmware ≥ 1.3 "unlock" (needs the Zwift app online), encryption, controller vibration, battery level, analog paddles beyond on/off, and editable gear tables.

## Capabilities

### New Capabilities
- `ride-controllers`: pairing Bluetooth ride controllers (Zwift Click, Click v2, Ride, Play), decoding their buttons, and what each button does during a ride.
- `virtual-shifting`: virtual gears for route rides on a controllable trainer: the gear table, gear to trainer resistance, shifting from controllers, the HUD and the keyboard, and the setting that turns it on.

### Modified Capabilities
- None. The trainer, heart rate and existing − + controls keep their behaviour; controllers and gears are added beside them.

## Impact

- GDScript: `scripts/trainer_service.gd` (controller slot, gears), new `scripts/zwift_controller.gd`, `scripts/hud_format.gd`, `scenes/devices_screen.gd`, `scenes/ride_screen.gd`, `scripts/web_ble_backend.gd` (JS shim).
- Native: `native/ble/src/lib.rs` and `native/android-ble/.../CycklingBlePlugin.kt` gain a "controller" scan kind, the Zwift service ids and write-without-response. The libraries need rebuilding for the controller to work on desktop and Android.
- Tests: `tests/test_trainer.gd` (decoding, handshake, gear maths, routing).
- Settings: `user://settings.json` gains `virtual_shifting`; `user://devices.json` remembers the controller.
