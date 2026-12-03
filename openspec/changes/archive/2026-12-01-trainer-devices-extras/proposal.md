# Proposal

## Why

The devices screen pairs a trainer but leaves riders stuck in common cases: a trainer that reads power wrong and needs a spin-down, a climb the trainer can't hold, a Chromebook that only finds trainers when the service filter is off, a second app (Zwift, the maker's app) that already holds control, and no way to tell before buying or pairing whether a trainer works. These are the remaining Devices items in `TODO.md` (Controllers is done).

## What Changes

- **Trainer details** fold on the trainer card: **Calibrate** runs an FTMS spin-down (control point op 0x13) with step-by-step prompts read from the trainer's status notifications; **Trainer mass** (the rider weight the trainer assumes; unset by default, so nothing changes for current riders) scales the grade sent so climbs feel right for the rider's real weight; **Max grade** (5–20 %, default 20 %) caps steeper roads.
- **"Show all devices"** switch (saved on the device): the trainer scan drops its service filter and lists every named device; a device without FTMS or Cycling Power is still refused after connecting, as today.
- **"Another app holds the trainer"** state: when the trainer refuses control or reports control lost, the card says so, the ride keeps recording the trainer's power, the app asks again every 10 s, and ERG/level/simulation resume when control is granted.
- **Supported trainers list**: a new screen opened from the devices screen with search, filter chips with counts (Tested / Should work / Power only / Not supported), models grouped by brand, and a note per model that expands on tap. Data ships in `data/trainers.json`.
- **Wake hint**: while a listing scan runs, the found list shows "Wake it by turning the pedals, then pick it from the list." even before anything is found.

## Capabilities

### New Capabilities
- `supported-trainers`: the offline list of trainer models with their support status, search, status filters and per-model notes.

### Modified Capabilities
- `trainer-connection`: show-all-devices scan, the wake hint inside the scan list (Device cards), and the "another app holds the trainer" card state.
- `trainer-control`: taking control now waits for and retries control held by another app; simulation grade uses trainer mass and a user max grade; new spin-down calibration.

## Impact

- Code: `scripts/ble_protocol.gd` (spin-down encode, status decode, response params), `scripts/ble_device.gd` (held state, retry, status subscription, calibration), `scripts/trainer_service.gd` (settings, scanning flag, show-all), `scripts/ble_backend.gd` and the three backends (`native_ble_backend.gd` + `native/ble/src/lib.rs`, `android_ble_backend.gd` + `CycklingBlePlugin.kt`, `web_ble_backend.gd` JS shim) for an unfiltered scan, `scenes/devices_screen.gd`, new `scenes/supported_trainers.{gd,tscn}`, new `data/trainers.json`.
- Settings file `user://settings.json` gains `trainer_mass_kg`, `max_grade`, `show_all_devices` (old files load with defaults).
- Strings: French rows in `assets/i18n/strings.csv`, including the model notes.
- Tests: `tests/test_trainer.gd`, new trainer list tests, `tests/test_language.gd` source list.
