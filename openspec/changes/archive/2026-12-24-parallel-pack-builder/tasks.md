# Tasks

## 1. Measure

- [x] 1.1 Print a stderr line with elapsed seconds after each build stage (OSM read, heights, road graphs, ZIP)
- [x] 1.2 Time a Haute-Savoie build before any change and keep its pack for comparison

## 2. Parallel stages

- [x] 2.1 Read the PBF blocks on all cores in both OSM passes, gathering results in file order
- [x] 2.4 Simplify road shapes on all cores, numbering nodes in way order as before
- [x] 2.2 Prepare the height tiles on all cores, keeping tile order
- [x] 2.3 Deflate the pack entries on all cores and write them raw in the old order

## 3. Verify

- [x] 3.1 `cargo test --release` passes in native/ridepack
- [x] 3.2 A Haute-Savoie build after the change has the same entries, order and entry bytes as the one before
- [x] 3.3 Time the Haute-Savoie build again, and the France OSM read
