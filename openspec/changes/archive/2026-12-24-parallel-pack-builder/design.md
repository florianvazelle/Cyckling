# Design

## Context

`ridepack build` runs four stages one after another: OSM read (two passes over the PBF), height tiles, road graphs (`graph.rs`), ZIP writing. Each was serial.

## Goals / Non-Goals

**Goals:** use all cores in the OSM read, the height tiles and the ZIP deflate; same pack bytes as before.

**Non-Goals:** parallel road graph build (`graph.rs` belongs to the route-editor work); memory reductions.

## Decisions

- **rayon** over hand-rolled `std::thread::scope` workers. `osmpbf` already depends on rayon, so it adds no crate and no build time, and each stage becomes an ordered `par_iter().collect()` instead of a channel-and-index worker pool written three times.
- **OSM read by block, in file order.** `osmpbf`'s `par_map_reduce` loses the order of elements. Instead the builder enumerates the PBF blobs, decodes and filters each on any core with `par_bridge`, then sorts the per-block results by blob index. Ways, node coordinates and towns end up in exactly the order of the serial read, whether or not the file is sorted by id.
- **Road simplification** (`osm::build_roads`) was 40% of the read: two SipHash `HashMap`s, serial. Node use counts now come from a parallel-sorted id array (binary search instead of hashing), each way is simplified on any core, and the node numbering stays a serial pass in way order, so node and way indices are unchanged.
- **Height tiles** run through an indexed `par_iter` (download if not cached, decode, encode, shade); `collect` keeps tile order. Downloads write to distinct `.part` files, so running them at once is safe.
- **ZIP**: each entry is deflated (level 9) into its own one-entry in-memory ZIP on any core, then `ZipWriter::merge_archive` copies them raw into the pack in the old order. Local headers and data are the same as `start_file`/`write_all` gave.

## Risks / Trade-offs

- [All raw entries and their compressed copies are in memory at once] → the raw entries were already held before writing; the compressed copies add about the pack's size.
- [ZIP timestamps are the build time, as before] → packs built at different minutes differ in the header time fields only; entry bytes are compared, not whole files.
