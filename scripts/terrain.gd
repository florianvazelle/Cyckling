class_name Terrain
## Ground height beside the road, from the route alone: a gravel shoulder at road level, a ditch, then hills that
## may rise above the road (banks and cuts) or fall away. Kept apart from FreeRideWorld so tests can read it.

## Ground columns on each side, offsets from the road centre (m): the road edge, the shoulder, the ditch, then out
## to the far edge of the terrain.
const COLUMNS := [3.0, 3.6, 4.5, 6.0, 9.0, 13.0, 19.0, 28.0, 42.0, 62.0, 90.0, 140.0, 220.0, 400.0]
const SHOULDER := 3.6
const DITCH := 4.5
const HILLS := 6.0  # hills start here, reaching full height by FULL
const FULL := 30.0
const NEAR := 90.0  # beyond this, hills grow with distance, for a deeper horizon
## Within this far of another part of the route (m), the ground stays below that road by GAP, rising at most 1 m
## per metre from 6 m off it, so a hairpin's upper road always sits on a slope.
const OTHER_ROAD := 20.0
const GAP := 0.5

static var _route: Route  # the route the caches below belong to
static var _noise: FastNoiseLite
static var _cells := {}  # Vector2i of a 20 m cell -> sample indices in it
static var _clear := {}  # Vector2i(sample, side) -> clearance


## Height of the ground above the road at sample i (negative below it), at a lateral offset (positive is right).
static func height(route: Route, areas: Array[String], i: int, offset: float) -> float:
	_prepare(route)
	var reach := absf(offset)
	if reach <= SHOULDER:
		return 0.0
	var at := Scenery.point(route, i, offset)
	var n := clampf(_noise.get_noise_2d(at.x, at.z) / 0.6, -1.0, 1.0)  # 2-octave simplex stays within about ±0.6
	var ditch := -(0.3 + 0.3 * absf(n))
	if reach <= DITCH:
		return lerpf(0.0, ditch, (reach - SHOULDER) / (DITCH - SHOULDER))
	var b := Areas.blend(areas, i)
	var rise := lerpf(Areas.DEFS[b.a].rise, Areas.DEFS[b.b].rise, b.t)
	var fall := 8.0 * Areas.hill(areas, i)
	var hill := n * (rise if n > 0.0 else fall)
	hill *= smoothstep(HILLS, FULL, reach) * (1.0 + maxf(reach - NEAR, 0.0) / 200.0)
	var h := lerpf(ditch, hill, smoothstep(DITCH, HILLS + 3.0, reach))
	if reach > clearance(route, i, signf(offset)):
		h = minf(h, _below_other_roads(route, i, at))
	return h


## How far out from the centre at sample i, on one side, no other part of the route comes within OTHER_ROAD.
static func clearance(route: Route, i: int, side: float) -> float:
	_prepare(route)
	var key := Vector2i(i, int(side))
	if not _clear.has(key):
		var clear: float = COLUMNS[-1]
		for offset in COLUMNS:
			if offset >= HILLS and _below_other_roads(route, i, Scenery.point(route, i, side * offset)) < INF:
				clear = offset - 1.0
				break
		_clear[key] = clear
	return _clear[key]


## The highest the ground at a point may be, relative to the road at sample i, given the other roads around it.
static func _below_other_roads(route: Route, i: int, at: Vector3) -> float:
	var limit := INF
	var cell := Vector2i(floori(at.x / OTHER_ROAD), floori(at.z / OTHER_ROAD))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for j: int in _cells.get(cell + Vector2i(dx, dz), []):
				var off := Vector2(route.pos[j].x - at.x, route.pos[j].z - at.z).length()
				# Our own road is never nearer than the point's own offset; anything that is, is another part.
				if off < OTHER_ROAD and off < Vector2(route.pos[i].x - at.x, route.pos[i].z - at.z).length() - 1.0:
					limit = minf(limit, route.pos[j].y - route.pos[i].y - GAP + maxf(off - HILLS, 0.0))
	return limit


static func _prepare(route: Route) -> void:
	if route == _route:
		return
	_route = route
	_noise = FastNoiseLite.new()
	_noise.seed = hash(route.name)
	_noise.frequency = 1.0 / 160.0
	_noise.fractal_octaves = 2
	_cells = {}
	_clear = {}
	for j in route.pos.size():
		var cell := Vector2i(floori(route.pos[j].x / OTHER_ROAD), floori(route.pos[j].z / OTHER_ROAD))
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(j)
