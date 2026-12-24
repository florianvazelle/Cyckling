# Proposal

## Why

A France pack takes 13 minutes to build on an 8-core machine, and the user time equals the wall time: every stage runs on one core.

## What Changes

- The builder reads the OpenStreetMap extract on all cores (both passes: ways, then node coordinates and towns).
- Road shapes are simplified on all cores; node numbering stays in way order.
- Height tiles are fetched from the cache, decoded, encoded and shaded on all cores.
- Pack entries are deflated on all cores and then written in order.
- Every stage gathers its results in the same order as before, so the pack's entries, their order and their bytes stay the same.
- Stage timings are printed to stderr.

## Capabilities

### New Capabilities

### Modified Capabilities
- `pack-builder`: builds use all available cores and give the same pack as a single-core build.

## Impact

- `native/ridepack/src/osm.rs`, `native/ridepack/src/main.rs`, `native/ridepack/Cargo.toml`.
- New direct dependency `rayon` (already in the build through `osmpbf`, so nothing new is downloaded or compiled).
- The road graph build (`graph.rs`) stays single-threaded.
