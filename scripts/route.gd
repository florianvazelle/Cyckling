class_name Route
extends RefCounted
## A route sampled at even steps of about 10 m: smoothed elevation, grade, coordinates and local 3D positions.

const STEP := 10.0
const SMOOTH_HALF_WINDOW := 4  # 9 samples, about 90 m
const SMOOTH_HALF_WINDOW_PACK := 20  # map pack heights on a road along a valley side are noisier: about 410 m
const MAX_GRADE := 25.0
const EARTH_RADIUS := 6371000.0
const GENERATED_BASE := 200.0  # generated hills swing about ±60 m around this, so the altitude shown is never negative

var name := ""
var lat := PackedFloat64Array()
var lon := PackedFloat64Array()
var ele := PackedFloat32Array()
var grade := PackedFloat32Array()
var pos := PackedVector3Array()  # x east, y up (relative to start), -z north
var step := STEP
var distance := 0.0
var ascent := 0.0
var ascent_to := PackedFloat32Array()  # metres climbed from the start to each sample
var has_elevation := true
var elevation_source := "gpx"  # "pack" when filled from map pack heights, "none" when flat
var _climbs = null  # cached by climbs()


## Parses GPX track or route points; returns null when the file has fewer than 2 usable points.
## heights(lat, lon) -> metres or NAN fills the elevation when no point has any (map packs).
static func from_gpx(text: String, fallback_name := "Imported route", heights := Callable()) -> Route:
	var parser := XMLParser.new()
	if text.is_empty() or parser.open_buffer(text.to_utf8_buffer()) != OK:
		return null
	var points := []  # [lat, lon, ele or null]
	var route_name := ""
	var reading := ""
	while parser.read() == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag := parser.get_node_name()
				if tag in ["trkpt", "rtept"]:
					var la := parser.get_named_attribute_value_safe("lat")
					var lo := parser.get_named_attribute_value_safe("lon")
					if la.is_valid_float() and lo.is_valid_float():
						points.append([la.to_float(), lo.to_float(), null])
				elif tag == "ele" and not points.is_empty():
					reading = "ele"
				elif tag == "name" and route_name == "":
					reading = "name"
			XMLParser.NODE_TEXT:
				var data := parser.get_node_data().strip_edges()
				if reading == "ele" and data.is_valid_float():
					points.back()[2] = data.to_float()
				elif reading == "name" and data != "":
					route_name = data
				reading = ""
			XMLParser.NODE_ELEMENT_END:
				reading = ""
	return from_points(points, route_name if route_name else fallback_name, heights)


static func from_points(points: Array, route_name: String, heights := Callable()) -> Route:
	if points.size() < 2:
		return null
	var r := Route.new()
	r.name = route_name
	if heights.is_valid() and points.all(func(p): return p[2] == null):
		for p in points:
			var h: float = heights.call(p[0], p[1])
			if not is_nan(h):
				p[2] = h
		if points.any(func(p): return p[2] != null):
			r.elevation_source = "pack"
	r.has_elevation = _fill_elevation(points)
	if not r.has_elevation:
		r.elevation_source = "none"
	var smooth := SMOOTH_HALF_WINDOW_PACK if r.elevation_source == "pack" else SMOOTH_HALF_WINDOW
	var cumulative := [0.0]
	for i in range(1, points.size()):
		cumulative.append(cumulative[i - 1] + haversine(points[i - 1][0], points[i - 1][1], points[i][0], points[i][1]))
	var total: float = cumulative.back()
	if total < STEP:
		return null
	var count := ceili(total / STEP) + 1
	r.step = total / (count - 1)
	r.distance = total
	var raw := PackedFloat32Array()
	var j := 0
	for k in count:
		var d := minf(k * r.step, total)
		while j < points.size() - 2 and cumulative[j + 1] < d:
			j += 1
		var span: float = cumulative[j + 1] - cumulative[j]
		var t: float = 0.0 if span <= 0.0 else clampf((d - cumulative[j]) / span, 0.0, 1.0)
		r.lat.append(lerpf(points[j][0], points[j + 1][0], t))
		r.lon.append(lerpf(points[j][1], points[j + 1][1], t))
		raw.append(lerpf(points[j][2], points[j + 1][2], t))
	for i in count:
		var half := mini(smooth, mini(i, count - 1 - i))  # symmetric, so ends and straight slopes are kept
		var sum := 0.0
		for k in range(i - half, i + half + 1):
			sum += raw[k]
		r.ele.append(sum / (2 * half + 1))
	for i in count:
		var a := mini(i, count - 2)
		r.grade.append(clampf((r.ele[a + 1] - r.ele[a]) / r.step * 100.0, -MAX_GRADE, MAX_GRADE))
		if i > 0:
			r.ascent += maxf(r.ele[i] - r.ele[i - 1], 0.0)
		r.ascent_to.append(r.ascent)
	var metres_per_degree := EARTH_RADIUS * PI / 180.0
	var cos_lat := cos(deg_to_rad(r.lat[0]))
	for i in count:
		r.pos.append(Vector3((r.lon[i] - r.lon[0]) * cos_lat * metres_per_degree, r.ele[i] - r.ele[0],
			-(r.lat[i] - r.lat[0]) * metres_per_degree))
	return r


## A rolling 200 km winding road with no coordinates, for rides without a route; the same seed gives the same road.
## shortcut: fixed length, generate further on demand if anyone ever rides that far.
static func generated(seed: int) -> Route:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var r := Route.new()
	r.name = "Generated road %d" % seed
	var count := 20001
	r.distance = (count - 1) * STEP
	# Heading stays within ±70° of north, so the road always moves forward and can't cross itself.
	var waves := [[deg_to_rad(45.0), rng.randf_range(300.0, 500.0), rng.randf() * TAU],
		[deg_to_rad(25.0), rng.randf_range(120.0, 200.0), rng.randf() * TAU]]
	# Rolling hills as [amplitude, length, phase] in metres: grades stay under about 8 % (amplitude / length)
	# and the rise under 120 m, below a mountain climb.
	var hills := [[rng.randf_range(35.0, 50.0), rng.randf_range(1000.0, 1400.0), rng.randf() * TAU],
		[rng.randf_range(6.0, 10.0), rng.randf_range(300.0, 400.0), rng.randf() * TAU]]
	for i in count:
		var e := GENERATED_BASE
		for h in hills:
			e += h[0] * sin(i * STEP / h[1] + h[2])
		r.ele.append(e)
	var p := Vector3.ZERO
	for i in count:
		p.y = r.ele[i] - r.ele[0]
		r.pos.append(p)
		var a := mini(i, count - 2)
		r.grade.append((r.ele[a + 1] - r.ele[a]) / STEP * 100.0)
		if i > 0:
			r.ascent += maxf(r.ele[i] - r.ele[i - 1], 0.0)
		r.ascent_to.append(r.ascent)
		var heading := 0.0
		for w in waves:
			heading += w[0] * sin(i * STEP / w[1] + w[2])
		p += Vector3(sin(heading), 0.0, -cos(heading)) * STEP
	return r


## Missing elevation takes the nearest known value; returns false (all set to 0) when none is known.
static func _fill_elevation(points: Array) -> bool:
	var known := []
	for i in points.size():
		if points[i][2] != null:
			known.append(i)
	if known.is_empty():
		for p in points:
			p[2] = 0.0
		return false
	var k := 0
	for i in points.size():
		while k < known.size() - 1 and absi(known[k + 1] - i) <= absi(known[k] - i):
			k += 1
		if points[i][2] == null:
			points[i][2] = points[known[k]][2]
	return true


static func haversine(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
	var dlat := deg_to_rad(lat2 - lat1)
	var dlon := deg_to_rad(lon2 - lon1)
	var a := sin(dlat / 2) ** 2 + cos(deg_to_rad(lat1)) * cos(deg_to_rad(lat2)) * sin(dlon / 2) ** 2
	return 2.0 * EARTH_RADIUS * asin(sqrt(minf(a, 1.0)))


## The climbs, as [{start, end, gain}] in metres: low to peak, ending when the road drops 10 m below the peak.
## Kept when at least 500 m long, 30 m gain and 3 % average. Empty without elevation.
func climbs() -> Array:
	if _climbs != null:
		return _climbs
	_climbs = []
	if not has_elevation:
		return _climbs
	var low := 0
	var peak := 0
	for i in ele.size():
		if ele[peak] - ele[i] >= 10.0:
			_add_climb(low, peak)
			low = i
			peak = i
		elif ele[i] < ele[low] or ele[i] <= ele[low] and peak == low:
			low = i  # on the flat the low moves forward, so a climb starts where the road starts rising
			peak = i
		elif ele[i] > ele[peak]:
			peak = i
	_add_climb(low, peak)
	return _climbs


func _add_climb(low: int, peak: int) -> void:
	var length := (peak - low) * step
	var gain := ele[peak] - ele[low]
	if length >= 500.0 and gain >= 30.0 and gain / length >= 0.03:
		_climbs.append({"start": low * step, "end": peak * step, "gain": gain})


## Random intermediate sprints for one ride, as [{start, end, length}] in metres, sorted: one per full 5 km (at most 5),
## 200, 300 or 500 m long, from 1 km to 500 m before the finish, clear of climbs and 1 km apart. The same seed gives the same sprints.
func sprints(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kept := []
	for n in mini(int(distance / 5000.0), 5):
		for attempt in 20:  # a crowded or hilly route just gets fewer
			var length: int = [200, 300, 500][rng.randi() % 3]
			var start := rng.randf_range(1000.0, distance - 500.0 - length)
			var end := start + length
			var clear := climbs().all(func(c): return end < c.start or start > c.end) \
				and kept.all(func(s): return end + 1000.0 <= s.start or start >= s.end + 1000.0)
			if clear:
				kept.append({"start": start, "end": end, "length": length})
				break
	kept.sort_custom(func(a, b): return a.start < b.start)
	return kept


## Fractional sample index at a distance along the route.
func index_at(d: float) -> float:
	return clampf(d / step, 0.0, pos.size() - 1.0)


func grade_at(d: float) -> float:
	return grade[int(index_at(d))]


## Metres climbed from the start to distance d; never goes down.
func climbed_at(d: float) -> float:
	return ascent_to[int(index_at(d))]


func ele_at(d: float) -> float:
	var f := index_at(d)
	var i := mini(int(f), ele.size() - 2)
	return lerpf(ele[i], ele[i + 1], f - i)


func lat_lon_at(d: float) -> Vector2:
	var f := index_at(d)
	var i := mini(int(f), lat.size() - 2)
	return Vector2(lerpf(lat[i], lat[i + 1], f - i), lerpf(lon[i], lon[i + 1], f - i))


func position_at(d: float) -> Vector3:
	var f := index_at(d)
	var i := mini(int(f), pos.size() - 2)
	return pos[i].lerp(pos[i + 1], f - i)


## Horizontal travel direction at a distance (unit vector). Taken over one sample around d, so it turns smoothly
## instead of jumping where samples meet.
func direction_at(d: float) -> Vector3:
	var dir := position_at(d + step * 0.5) - position_at(d - step * 0.5)
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
