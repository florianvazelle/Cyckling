# Proposal

## Why

A new rider lands on Home with a profile called "Rider", no trainer and a default 200 W FTP, and has to find the profile, Devices and ramp test on their own. A short guided first run gets them named, connected and (if they want) measured before their first ride.

## What Changes

- On the first launch, the app runs a three-step tour instead of opening Home:
  1. "Who's riding?" without a Back button, even with one profile, so the rider can pick or add themselves.
  2. Devices, only when no trainer is remembered or connected, with "Next" instead of "Done".
  3. A "Measure your FTP" question on Home, only when the active profile's FTP is still the default: "Ramp test (20 min)" or "Later".
- Each tour screen shows "Step N of 3".
- The tour runs once per install: once the rider has picked a profile it never starts again. Installs that already had profiles never see it.
- The bench run skips the tour, as it already skips the picker.

## Capabilities

### New Capabilities
- `first-run-tour`: the guided first launch: which steps show, when each is skipped, how it ends and that it runs once.

### Modified Capabilities
- `rider-profile`: "Choosing the active profile" opens the tour's "Who's riding?" on the first launch even with one profile.

## Impact

- scenes/main_menu.gd (starts and routes the tour, FTP step), scenes/profile_picker.gd (no footer during the tour), scenes/devices_screen.gd (Next, step line).
- scripts/rider_profile.gd: a `toured` flag kept in profiles.json.
- New scripts/first_run_tour.gd (tour step and the pure next-step rule) and tests/test_tour.gd.
- assets/i18n/strings.csv: new strings with French.
