# `.ridepack` format, version 2

A map pack is a ZIP file (deflate) holding exactly these entries:

```
manifest.json
heights/<tile>.bin    one per 1°x1° tile within 500 m of the pack's roads, when it has land
shade/<tile>.bin      relief shading of each heights tile, for the route editor's map
roads/coarse.bin      the big roads (classes 0–1) of the whole pack, as one road graph
roads/<tile>.bin      every road inside one 1°x1° tile, as one road graph
towns.bin
```

The game never extracts a pack. It reads entries by name, and only these names: `manifest.json`, the `tiles` and `road_tiles` the manifest lists under `heights/`, `shade/` and `roads/`, `roads/coarse.bin` and `towns.bin`. All integers are little-endian.

Version 1 had a single `roads.bin` (every node of the pack delta-coded from the previous one) and no `shade/` or `roads/` entries. The game still reads version 1 packs for their heights.

## manifest.json

```json
{
  "format": 2,
  "name": "Haute-Savoie",
  "bounds": [45.68, 5.80, 46.42, 7.05],
  "tiles": ["N45E005", "N45E006", "N46E006"],
  "road_tiles": ["N45E005", "N45E006", "N46E006"],
  "credits": ["© OpenStreetMap contributors (ODbL)", "Copernicus DEM GLO-90 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA"],
  "built": "2026-12-23"
}
```

- `format`: an integer. A game reads packs whose format is at most the one it knows.
- `bounds`: `[south, west, north, east]` in degrees, around the pack's roads.
- `road_tiles`: names of the `roads/` tile entries, one per tile with roads.
- `tiles`: names of the heights and shading entries, `[NS]dd[EW]ddd`, from the tile's south-west corner (`N45E006` covers 45–46°N, 6–7°E; `S01W072` covers 1–0°S, 72–71°W).

## heights/&lt;tile&gt;.bin

| Bytes | Field |
|---|---|
| 4 | magic `RPH1` |
| 2 | `u16` width (columns) |
| 2 | `u16` height (rows) |
| 2·width·height | `i16` deltas, row by row, north to south |

- **Grid:** sample (row `i`, column `j`) is at latitude `north - i / height` and longitude `west + j / width`. Row 0 lies on the tile's north edge and column 0 on its west edge. The south edge and the east edge belong to the next tiles.
- **Size:** for Copernicus GLO-90, height is 1200, and width is 1200 below 50°, 800 from 50° to 60°, then fewer.
- **Values:** whole metres. Sea and no-data are 0.
- **Deltas:** the value at (i, j) is the value at (i, j-1) plus the delta. The value at (i, 0) is the value at (i-1, 0) plus the delta. The value at (0, 0) is its own delta.
- **Checks:** an entry is valid only if its size is exactly `8 + 2·width·height`.

## shade/&lt;tile&gt;.bin

| Bytes | Field |
|---|---|
| 4 | magic `RPS1` |
| 2 | `u16` width |
| 2 | `u16` height |
| width·height | `u8` grey levels, row by row, north to south |

- 256×256 per tile, lit from the north-west (azimuth 315°, altitude 45°): 255 faces the sun, flat ground is about 180.

## roads/coarse.bin and roads/&lt;tile&gt;.bin: road graphs

| Bytes | Field |
|---|---|
| 4 | magic `RPG2` |
| varint | node count N |
| N × 2 varints | nodes: zigzag latitude delta, zigzag longitude delta, in microdegrees, each from the previous node of this file (the first from 0) |
| varint | edge count E |
| E × … | edge headers |
| … | edge shapes, in the same order as the headers |

Each edge header:

| Bytes | Field |
|---|---|
| varint | zigzag from node minus the previous edge's from node (the first from 0) |
| varint | zigzag to node minus from node |
| 1 | class in the low 4 bits, flags in the high 4 bits |
| varint | shape point count n |

Each edge shape: n × 2 varints, the shape points strictly between the two nodes as zigzag latitude and longitude deltas, each from the previous point (the first from the from node).

- **Varints** are LEB128: 7 bits a byte, low bits first, high bit set on every byte but the last. **Zigzag** maps a signed value v to `(v << 1) ^ (v >> 63)`, so small negatives stay short.
- **Length** is not stored: the reader sums the haversine distances (Earth radius 6,371,000 m) from the from node through the shape to the to node, in `f64`, as the builder does.
- **Nodes** are junctions only: the ends of a road and every point two roads share. A road is split into edges there.
- **Tiles:** a road crossing a whole-degree line is cut there. The cut point, rounded to the microdegree, is written to both tiles, so the router joins tiles by matching node positions. A tile's entry holds every road piece inside it.
- **Big roads:** `roads/coarse.bin` holds classes 0–1, uncut, at the same points as the tiles.
- **Class:** 0 primary (and trunk), 1 secondary, 2 tertiary, 3 unclassified, 4 residential, 5 living street, 6 service, 7 cycleway, 8 track, 9 path (path, bridleway).
- **Flags:** bit 0 one-way from `from` to `to`, bit 1 bridge, bit 2 tunnel, bit 3 paved.
- **Left out:** motorway, motorway_link, footway, steps, construction, proposed, `access=private|no`, and `bicycle=no`.
- **Shape:** simplified with Douglas–Peucker at 5 m. A node shared by two ways, or that ends a way, is always kept.
- **Checks:** a graph is valid only if every node index is below N and the entry ends exactly after the last shape.

## towns.bin

| Bytes | Field |
|---|---|
| 4 | magic `RPT1` |
| 4 | `u32` count |

Then each town:

| Bytes | Field |
|---|---|
| 4 | `i32` latitude, microdegrees |
| 4 | `i32` longitude, microdegrees |
| 4 | `u32` population (0 when unknown) |
| 1 | `u8` place: 0 city, 1 town, 2 village |
| 2 | `u16` name length in bytes |
| … | name, UTF-8 |
