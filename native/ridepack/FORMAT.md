# `.ridepack` format, version 1

A map pack is a ZIP file (deflate) holding exactly these entries:

```
manifest.json
heights/<tile>.bin    one per 1°x1° tile within 500 m of the pack's roads, when it has land
roads.bin
towns.bin
```

The game never extracts a pack. It reads entries by name, and only these names: `manifest.json`, the `tiles` the manifest lists, `roads.bin` and `towns.bin`. All integers are little-endian.

## manifest.json

```json
{
  "format": 1,
  "name": "Haute-Savoie",
  "bounds": [45.68, 5.80, 46.42, 7.05],
  "tiles": ["N45E005", "N45E006", "N46E006"],
  "credits": ["© OpenStreetMap contributors (ODbL)", "Copernicus DEM GLO-90 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA"],
  "built": "2026-12-23"
}
```

- `format`: an integer. A game reads packs whose format is at most the one it knows.
- `bounds`: `[south, west, north, east]` in degrees, around the pack's roads.
- `tiles`: names of the heights entries, `[NS]dd[EW]ddd`, from the tile's south-west corner (`N45E006` covers 45–46°N, 6–7°E; `S01W072` covers 1–0°S, 72–71°W).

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

## roads.bin

| Bytes | Field |
|---|---|
| 4 | magic `RPR1` |
| 4 | `u32` node count N |
| 8·N | nodes: `i32` latitude delta, `i32` longitude delta, in microdegrees, each from the previous node (the first from 0) |
| 4 | `u32` way count W |
| W × … | ways |

Each way:

| Bytes | Field |
|---|---|
| 1 | `u8` class |
| 1 | `u8` flags |
| 4 | `u32` node count n (at least 2) |
| 4·n | `u32` node indices into the node table |

- **Class:** 0 primary (and trunk), 1 secondary, 2 tertiary, 3 unclassified, 4 residential, 5 living street, 6 service, 7 cycleway, 8 track, 9 path (path, bridleway).
- **Flags:** bit 0 one-way along the node order, bit 1 bridge, bit 2 tunnel, bit 3 paved.
- **Left out:** motorway, motorway_link, footway, steps, construction, proposed, `access=private|no`, and `bicycle=no`.
- **Shape:** simplified with Douglas–Peucker at 5 m. A node shared by two ways, or that ends a way, is always kept.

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
