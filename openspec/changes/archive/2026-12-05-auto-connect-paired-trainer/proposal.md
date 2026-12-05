# Proposal

## Why

A trainer that is already paired in the desktop's Bluetooth settings never connects in Cyckling: the rider has to remove it from the system first. And nothing connects by itself at app start; the rider must open the devices screen or start a ride. The remembered trainer, strap and controller should connect on their own when the app starts, paired or not.

Root cause (desktop, BlueZ through btleplug):

- A paired LE device is usually held connected by BlueZ, and a connected LE device stops advertising. btleplug reports devices BlueZ already knows once, as synthetic `DeviceDiscovered` events when the event stream opens (btleplug `bluez/adapter.rs:60`), before any scan. `native/ble/src/lib.rs:198` drops every event while no scan is running (`wanted.is_empty()`), so that one report is lost, and later scans see no advertisement. The trainer is never "found".
- `Connect` only works on devices reported in this session (`native/ble/src/lib.rs:260-261`, "That device is no longer in range."), so a remembered id cannot be connected directly even though BlueZ knows it.
- `TrainerService._ready` (`scripts/trainer_service.gd:67-73`) loads the remembered devices but never tries them; auto-connect only happens when a scan of that slot's kind finds the id (`scripts/trainer_service.gd:337`).

## What Changes

- Desktop library: a scan also reports matching devices the system already holds connected; connecting looks the id up among the devices the system knows when this session has not seen it.
- At app start, every remembered device (trainer, strap, controller) is tried through the existing calm reconnection loop (2, 4, 8, 16, 30 s, failures stay quiet), alongside one short search so the system learns devices it doesn't know yet. Choosing the simulated trainer or disconnecting a slot stops its pending attempts.

## Capabilities

### New Capabilities

### Modified Capabilities
- `trainer-connection`: remembered devices connect at app start; paired devices that no longer advertise are found and connected.

## Impact

- `native/ble/src/lib.rs` (rebuilt into `bin/libcyckling_ble.so`), `scripts/trainer_service.gd`, `tests/test_trainer.gd`.
- Web is unchanged (its chooser needs a user gesture). Android connects by address already; it gets the same start-up attempts.
