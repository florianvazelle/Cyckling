# Proposal

## Why

The app keeps exactly one rider profile, so a household sharing one trainer (for example two partners) mixes FTP, weight, ride history and settings. Workouts are scaled by the wrong FTP, physics uses the wrong weight, and the history and climb bests belong to nobody. Several local profiles on one device, picked "Netflix-style", fix this without adding accounts or a network.

## What Changes

- Up to 5 local profiles on the device, each with a name (1–20 characters, unique) and its own data.
- Per-profile data: rider fields (weight, FTP, bike weight, max HR, units, language, time of day), FTP nudge state, ride history and unfinished-ride recovery, climb bests, workout favourites/variants/imports, audio volumes and mute, ride-feel settings (grade difficulty, virtual shifting, trainer mass, max grade), and the rider look when `rider-avatar-and-feel` lands.
- Shared on the device: remembered Bluetooth devices, imported routes, and graphics settings (from `performance-platforms-sharing`).
- "Who's riding?" picker at launch, shown only when 2 or more profiles exist; it also adds a profile. With one profile the app starts on Home as today.
- Home shows the active profile's name and a Switch button that opens the picker.
- The profile screen can rename the active profile and delete it after confirmation (never the last one); deleting removes all its data.
- Existing installs keep all their data: the current data becomes the first profile, named "Rider", with no file moved.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `rider-profile`: "Single local profile" becomes "Local profiles" (several profiles, picker, switch, rename, delete, upgrade keeps existing data), plus a requirement listing which data is per profile and which is shared.

## Impact

- `scripts/rider_profile.gd` (Profile autoload): profile list, active profile, switch/add/rename/delete, re-pointing the per-profile paths.
- Path vars re-pointed on switch (already overridable for tests): `RiderProfile.path`/`nudge_path`, `RideHistory.dir`, `ClimbBests.dir`, `WorkoutLibrary.store_path`, `AudioService.settings_path`, `TrainerService.settings_path`, `RideRecorder.current_path`. `TrainerService.devices_path` and `RouteLibrary.import_dir` stay shared.
- New `scenes/profile_picker.tscn/.gd`; `scenes/main_menu.gd` (launch redirect, name + Switch); `scenes/profile_screen.gd` (rename, delete).
- New file `user://profiles.json`; new profiles live in `user://profiles/<id>/`.
- In-flight changes: `rider-avatar-and-feel` (`user://look.json`) should be per profile; `performance-platforms-sharing` (`user://graphics.json`) stays shared.
- Translations: new UI strings need French entries.
