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
## Real ground from map packs (real-terrain): the gap between the pack's heights and the route's own elevation is
## smoothed over OFFSET_HALF samples each way and taken out, so the real ground meets the road; coverage fades in and
## out over COVER_HALF samples where the route enters or leaves the packs; DETAIL is the noise on top of the 90 m grid.
const OFFSET_HALF := 50  # about 500 m
const COVER_HALF := 10  # about 200 m
const DETAIL := 3.0

static var _route: Route  # the route the caches below belong to
static var _noise: FastNoiseLite
static var _cells := {}  # Vector2i of a 20 m cell -> sample indices in it
static var _clear := {}  # Vector2i(sample, side) -> clearance
static var _offset := PackedFloat32Array()  # per sample: pack height minus route elevation, smoothed; empty with no pack
static var _cover := PackedFloat32Array()  # per sample: 0 off the packs, 1 well inside them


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
	if not _offset.is_empty() and _cover[i] > 0.0 and reach > HILLS:
		var real := _real(route, i, at)
		if not is_nan(real):
			# Past NEAR, FarGround carries the real ground on and the strip dives under it: its wide columns, fanned
			# from one part of a hairpin climb, would otherwise span another part and pass over its road.
			var target := real + n * DETAIL if reach <= NEAR else real - FarGround.SINK
			h = lerpf(h, target, smoothstep(HILLS, FULL, reach) * _cover[i])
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
	_prepare_real(route)


## The real ground at a local point, relative to the road at sample i; NAN where no pack has it.
static func _real(route: Route, i: int, at: Vector3) -> float:
	return pack_height(route, at) - _offset[i] - route.ele[i]


## The map packs' height at a local point (m above sea level); NAN where no pack has it.
static func pack_height(route: Route, at: Vector3) -> float:
	var metres_per_degree := Route.EARTH_RADIUS * PI / 180.0
	var lat := route.lat[0] - at.z / metres_per_degree
	var lon := route.lon[0] + at.x / (cos(deg_to_rad(route.lat[0])) * metres_per_degree)
	return RidePacks.height_at(lat, lon)


## True when map packs cover some of the route, so its ground follows real heights.
static func has_real(route: Route) -> bool:
	_prepare(route)
	return not _offset.is_empty()


## How much of the ground at sample i follows map packs: 0 off them (or with none), 1 well inside them.
static func cover(route: Route, i: int) -> float:
	_prepare(route)
	return 0.0 if _cover.is_empty() else _cover[i]


## Add to a pack height to get local y, with the real ground fitted to the road at sample j (needs has_real).
static func real_base(route: Route, j: int) -> float:
	_prepare(route)
	return route.pos[j].y - route.ele[j] - _offset[j]


static func _prepare_real(route: Route) -> void:
	_offset = PackedFloat32Array()
	_cover = PackedFloat32Array()
	var count := route.pos.size()
	if route.lat.size() != count or count == 0:  # the generated road has no coordinates
		return
	var raw := PackedFloat32Array()
	var found := false
	for k in count:
		raw.append(RidePacks.height_at(route.lat[k], route.lon[k]) - route.ele[k])
		found = found or not is_nan(raw[k])
	if not found:
		return
	_offset.resize(count)
	_cover.resize(count)
	# Running sums make both windows O(count), even on a 200 km route.
	var sum := PackedFloat64Array([0.0])
	var known := PackedInt32Array([0])
	for k in count:
		var ok := not is_nan(raw[k])
		sum.append(sum[k] + (raw[k] if ok else 0.0))
		known.append(known[k] + (1 if ok else 0))
	for k in count:
		var a := maxi(k - OFFSET_HALF, 0)
		var b := mini(k + OFFSET_HALF + 1, count)
		var n := known[b] - known[a]
		_offset[k] = (sum[b] - sum[a]) / n if n > 0 else 0.0
		var ca := maxi(k - COVER_HALF, 0)
		var cb := mini(k + COVER_HALF + 1, count)
		_cover[k] = smoothstep(0.0, 1.0, float(known[cb] - known[ca]) / (cb - ca))
