# Design

## Context

See proposal.md for the root cause. The desktop library keeps a map of peripherals reported during this session and only connects those. BlueZ, through btleplug, can list every device it knows (`adapter.peripherals()`), including paired and connected ones, with their resolved GATT services. `TrainerService` already has a calm retry loop (`_reconnect`, `_retry_dropped`) used after a drop: one attempt at a time per device, longer delays, quiet failures.

## Goals / Non-Goals

**Goals:** connect remembered devices at app start, paired or not; reuse the retry loop; no new UI.

**Non-Goals:** Web (its chooser needs a gesture); connecting more than one device per slot; changing the devices screen.

## Decisions

- **Start-up attempts reuse `_reconnect`.** `connect_remembered()` seeds an entry per remembered device (`next_at = now`, flagged `startup` so a success shows no "reconnected" message). Alternative: a search that auto-connects remembered ids. Rejected as the only path: a search lasts 30 s and stops at the first connect, so a trainer switched on later or a second device would be missed.
- **One search at start as well.** BlueZ only knows unpaired devices it has seen advertising; the search makes it see them so the next attempt (4 s later) succeeds.
- **Native `Connect` falls back to the devices BlueZ knows**, matched by id string (`PeripheralId` is not constructible from a string). Alternative: `add_peripheral` is unsupported on BlueZ.
- **Native `Scan` reports devices BlueZ holds connected** and that match the filter, right after starting discovery. Only connected ones: cached devices can be long out of range.
- **Only a real app start.** `_ready` defers the call and skips it when no main scene is running (`-s` test and capture scripts), so tests never touch the rider's devices.
- **`use_simulated` and `disconnect_kind` cancel pending attempts of their slot**; `_on_connected` cancels other pending attempts of the same slot so a late one never replaces the device in use.

## Risks / Trade-offs

- [The native worker handles commands one at a time; a connect to a known but switched-off device can block it until BlueZ times out] → Same as today's reconnection after a drop; the delays grow to 30 s.
- [An unpaired device that BlueZ forgets after the start-up search is only found again by a new search] → The devices screen searches on open.
- [Cannot be tested with hardware here] → Unit test with the fake backend; the rider checks with the real trainer.
