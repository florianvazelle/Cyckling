# Proposal

## Why

The top-right corner of Home is a long bar: the rider's name, then Switch, Profile and Devices. It is wide, and in small windows the name is hidden. A round button with the rider's initials shows who is riding in less space, in every window size, and is a familiar place to switch riders.

## What Changes

- Home shows a round button with the active rider's initials (for example "AB" for "Anna Berg") at the end of the top-right row.
- Pressing it opens the "Who's riding?" screen, as Switch does today.
- The separate rider name label and the Switch button are removed from Home. Profile and Devices stay as they are.
- The round button keeps showing in compact windows, where the name used to be hidden.
- Hovering the round button shows the rider's full name.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `rider-profile`: "Choosing the active profile" changes from "Home shows the name and a Switch button" to "Home shows a round button with the rider's initials that opens Who's riding?".

## Impact

- `scenes/ui.gd`: a new builder for the round initials button, so the look stays in the design system.
- `scenes/main_menu.gd`: builds the round button instead of the name label and Switch; `_fit` no longer hides the name.
- `tests/ui_check.gd`: checks the round button exists, shows the initials and opens the picker.
- No new translated strings (initials and the name are rider data, never translated).
