class_name Areas
## French landscapes beside the road (fields, forest, vineyard, mountain) and which one each 500 m chunk of a route is in.
## Kept apart from FreeRideWorld so tests can read it.

const CHUNK_SAMPLES := 50  # 500 m at the route's 10 m step
const LOWLAND := ["fields", "forest", "vineyard"]
## Lowland stretches, in chunks: 3 to 6 km.
const STRETCH := [6, 12]
## A stretch is mountain on a climb with this much gain, or this high above the route's lowest point (metres).
const MOUNTAIN_CLIMB_GAIN := 150.0
const MOUNTAIN_HEIGHT := 400.0

## Village crossings: length and the gap before each (samples), and the least gap after one (500 samples, 5 km).
const VILLAGE_LENGTH := [30, 50]
const VILLAGE_GAP := [100, 300]
const VILLAGE_SPACING := 500

## Fields colour bands start this far from the road centre (m), and change every BAND_SAMPLES samples (80 m);
## neighbours of the same colour join into longer bands.
const BAND_START := 16.0
const BAND_SAMPLES := 8

## Per area: ground colour, hill depth (times the base hills), the most the ground rises above the road (m), ground colour bands along the road (or none), the
## props scattered in each chunk on High as {model: [count, min, max distance from the road centre]}, and optionally
## "lines" (models one of which lines the road, see Scenery.line_spots), "rows" (a model in rows, Scenery.row_spots)
## and "peaks" ([min, max] distant peaks per chunk on the horizon).
const DEFS := {
	"fields": {"ground": Color(0.47, 0.62, 0.3), "hill": 0.6, "rise": 4.0,
		"bands": [Color(0.47, 0.62, 0.3), Color(0.8, 0.68, 0.32), Color(0.86, 0.72, 0.2)],
		"lines": ["plane_tree", "poplar"],
		"props": {"tree_pine": [3, 14.0, 85.0], "tree_round": [5, 12.0, 85.0], "tree_birch": [4, 12.0, 60.0],
			"bush": [14, 8.0, 70.0], "rock": [4, 9.0, 80.0], "fence": [6, 6.5, 7.5],
			"stone_wall": [3, 8.0, 9.5], "hay_bale": [10, 20.0, 60.0], "house": [1, 22.0, 45.0], "barn": [1, 28.0, 55.0],
			"farmhouse": [1, 30.0, 60.0], "signpost": [1, 4.3, 4.8], "field_gate": [2, 7.0, 8.0], "power_pole": [3, 6.5, 8.0],
			"flower_patch": [8, 4.5, 30.0], "bollard": [4, 4.0, 4.2], "bush_flowering": [3, 8.0, 60.0]}},
	"forest": {"ground": Color(0.3, 0.45, 0.22), "hill": 1.0, "rise": 8.0, "bands": [],
		"props": {"tree_pine": [30, 7.0, 85.0], "tree_round": [16, 7.0, 85.0], "tree_birch": [10, 7.0, 60.0],
			"bush": [22, 5.0, 70.0], "rock": [10, 6.0, 80.0], "stone_wall": [2, 8.0, 9.5],
			"house": [1, 22.0, 45.0], "signpost": [1, 4.3, 4.8], "bollard": [5, 4.0, 4.2], "flower_patch": [3, 4.5, 15.0]}},
	"vineyard": {"ground": Color(0.56, 0.56, 0.33), "hill": 1.2, "rise": 6.0, "bands": [], "rows": "vine_row",
		"props": {"stone_hut": [1, 18.0, 40.0], "tree_round": [5, 15.0, 85.0], "tree_birch": [2, 15.0, 60.0], "bush": [8, 8.0, 70.0],
			 "rock": [3, 9.0, 80.0], "fence": [3, 6.5, 7.5], "stone_wall": [10, 8.0, 9.5],
			"house": [1, 22.0, 45.0], "farmhouse": [1, 30.0, 60.0], "signpost": [1, 4.3, 4.8], "power_pole": [2, 6.5, 8.0],
			"bollard": [4, 4.0, 4.2], "flower_patch": [5, 4.5, 25.0], "bush_flowering": [2, 8.0, 50.0]}},
	"mountain": {"ground": Color(0.4, 0.52, 0.3), "hill": 2.5, "rise": 25.0, "bands": [], "peaks": [3, 5],
		"props": {"tree_pine": [26, 8.0, 85.0], "tree_birch": [4, 10.0, 60.0], "rock": [20, 5.0, 85.0], "bush": [8, 6.0, 70.0],
			 "fence": [2, 6.5, 7.5], "stone_wall": [3, 8.0, 9.5], "chalet": [1, 24.0, 55.0],
			"signpost": [1, 4.3, 4.8], "bollard": [8, 4.0, 4.2], "power_pole": [2, 6.5, 8.0]}},
}


## The areas around sample i and how far it is into the change. A chunk followed by a different area is the
## transition: t runs from 0 to 1 across it, and is 0 everywhere else. Depends on i only, so chunks meet without seams.
static func blend(areas: Array[String], i: int) -> Dictionary:
	var c := mini(i / CHUNK_SAMPLES, areas.size() - 1)
	var next: String = areas[mini(c + 1, areas.size() - 1)]
	var t := float(i - c * CHUNK_SAMPLES) / CHUNK_SAMPLES if next != areas[c] else 0.0
	return {"a": areas[c], "b": next, "t": t}


## Hill depth at sample i, blended across a transition.
static func hill(areas: Array[String], i: int) -> float:
	var b := blend(areas, i)
	return lerpf(DEFS[b.a].hill, DEFS[b.b].hill, b.t)


## Ground colour at sample i on one side (-1 left, 1 right); outer is beyond BAND_START, where fields show bands.
static func ground(areas: Array[String], key: String, i: int, side: float, outer: bool) -> Color:
	var b := blend(areas, i)
	return _tint(b.a, key, i, side, outer).lerp(_tint(b.b, key, i, side, outer), b.t)


static func _tint(area: String, key: String, i: int, side: float, outer: bool) -> Color:
	var bands: Array = DEFS[area].bands
	if not outer or bands.is_empty():
		return DEFS[area].ground
	return bands[posmod(hash([key, i / BAND_SAMPLES, side]), bands.size())]


## Every model any area places.
static func prop_names() -> Array:
	var names := []
	for area in DEFS:
		for name in DEFS[area].props.keys() + DEFS[area].get("lines", []) + ([DEFS[area].rows] if DEFS[area].has("rows") else []) \
				+ (["peak"] if DEFS[area].has("peaks") else []):
			if name not in names:
				names.append(name)
	return names


## One area per chunk, worked out from the route alone, so the same route always gives the same journey.
static func along(route: Route) -> Array[String]:
	var count := ceili((route.pos.size() - 1) / float(CHUNK_SAMPLES))
	var areas: Array[String] = []
	areas.resize(count)
	var mountain := _mountain(route, count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(route.name)
	var previous := ""
	var c := 0
	while c < count:
		if mountain[c]:
			areas[c] = "mountain"
			previous = "mountain"
			c += 1
			continue
		var run_end := c
		while run_end < count and not mountain[run_end]:
			run_end += 1
		while c < run_end:
			var length := rng.randi_range(STRETCH[0], STRETCH[1])
			if run_end - c - length < STRETCH[0]:  # a short leftover joins this stretch
				length = run_end - c
			var choices := LOWLAND.filter(func(area): return area != previous)
			previous = choices[rng.randi() % choices.size()]
			for k in length:
				areas[c + k] = previous
			c += length
	return areas


## Village crossings along the route as {start, end} sample ranges, worked out from the route alone: in lowland
## areas only, 30 to 50 samples long, a 1 to 3 km gap before each and at least 5 km between them.
## They refine the areas rather than being one: a village in the fields is still in the fields.
static func villages(route: Route) -> Array:
	var areas := along(route)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([route.name, "villages"])
	var found := []
	var i := rng.randi_range(VILLAGE_GAP[0], VILLAGE_GAP[1])
	while i + VILLAGE_LENGTH[1] < route.pos.size() - 1:
		var end := i + rng.randi_range(VILLAGE_LENGTH[0], VILLAGE_LENGTH[1])
		if range(i, end + 1).all(func(k): return areas[mini(k / CHUNK_SAMPLES, areas.size() - 1)] != "mountain"):
			found.append({"start": i, "end": end})
			i = end + VILLAGE_SPACING + rng.randi_range(0, VILLAGE_GAP[1])
		else:
			i += CHUNK_SAMPLES  # try again past the mountain
	return found


## Whether each chunk's middle is on a big climb or high ground; runs under 2 chunks don't count.
static func _mountain(route: Route, count: int) -> Array[bool]:
	var mountain: Array[bool] = []
	mountain.resize(count)
	if not route.has_elevation:
		return mountain
	var lowest: float = Array(route.ele).min()
	var big := route.climbs().filter(func(climb): return climb.gain >= MOUNTAIN_CLIMB_GAIN)
	for c in count:
		var i := mini(c * CHUNK_SAMPLES + CHUNK_SAMPLES / 2, route.pos.size() - 1)
		var d := i * route.step
		mountain[c] = route.ele[i] >= lowest + MOUNTAIN_HEIGHT or big.any(func(climb): return d >= climb.start and d <= climb.end)
	for c in count:  # a short ramp doesn't flicker into mountain
		if mountain[c] and not (c > 0 and mountain[c - 1]) and not (c + 1 < count and mountain[c + 1]):
			mountain[c] = false
	return mountain
