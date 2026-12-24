class_name RouteDraft
extends RefCounted
## A route being drawn on a format 2 map pack: points snapped to roads and the legs between them, found by the
## RoadRouter GDExtension (native/ble). Zoomed out, legs follow the pack's big roads; zoomed in to FINE_AREA square
## degrees or less (about a département), they follow every road of the tiles in view. A leg keeps the way it was
## drawn with.

const FINE_AREA := 3.0  # square degrees of latitude × longitude in view; at most 9 tiles touched, usually 4 to 6
const COARSE_CAP := 300000.0  # metres by road for one zoomed-out leg
const FINE_CAP := 200000.0  # a zoomed-in leg is held inside the tiles in view anyway
const BRIDGE := 30.0  # metres: a point further than this from the big roads reaches them by small roads first

var pack := {}
var router: RefCounted  # RoadRouter, typed loosely: the class exists only when the GDExtension loaded
var points: Array[Vector2] = []  # (lat, lon) of each point, on a road
var legs := []  # legs[i] joins points[i] to points[i + 1]: {fine: bool, points: PackedFloat64Array [lat, lon, ...]}
var _in_view: Array[String] = []  # road tiles the view asked for; others loaded for a bridge stay until the view moves


## Whether drawing is possible here: a format 2 pack installed and the router library loaded.
static func available() -> bool:
	return not RidePacks.road_pack().is_empty() and ClassDB.class_exists("RoadRouter")


## Loads the big roads of the road pack. False when there is none or it can't be read.
func open() -> bool:
	pack = RidePacks.road_pack()
	if pack.is_empty() or not ClassDB.class_exists("RoadRouter"):
		return false
	router = ClassDB.instantiate("RoadRouter")
	return router.load_coarse(RidePacks.entry(pack, "roads/coarse.bin"))


## The pack's road tiles inside [south, west, north, east] degrees.
func tiles_in(area: Array) -> Array[String]:
	var out: Array[String] = []
	for la in range(floori(area[0]), floori(area[2]) + 1):
		for lo in range(floori(area[1]), floori(area[3]) + 1):
			var name := RidePacks.tile_name(la, lo)
			if name in pack.road_tiles:
				out.append(name)
	return out


## Called when the view settles: loads the tiles in view when they are few enough and drops the rest. Returns
## whether the view is zoomed in (every road shown and used).
func set_view(area: Array) -> bool:
	var fine: bool = (area[2] - area[0]) * (area[3] - area[1]) <= FINE_AREA
	_in_view = tiles_in(area) if fine else ([] as Array[String])
	for name in router.loaded_tiles():
		if not name in _in_view:
			router.drop_tile(name)
	for name in _in_view:
		_load(name)
	return fine


func _load(name: String) -> bool:
	if name in router.loaded_tiles():
		return true
	return name in pack.road_tiles and router.load_tile(name, RidePacks.entry(pack, "roads/%s.bin" % name))


## Adds a point near (lat, lon), with the leg to it from the last point. Returns "" or the reason it was not added,
## untranslated.
func add(lat: float, lon: float, fine: bool) -> String:
	if points.is_empty():
		var at: PackedFloat64Array = router.snap(lat, lon, fine)
		if at.is_empty():
			return "No road near this point."
		points.append(Vector2(at[0], at[1]))
		return ""
	var from := points.back() as Vector2
	var way := PackedFloat64Array()
	if fine:
		if not RidePacks.tile_name(lat, lon) in router.loaded_tiles():
			return "Zoom out to draw a longer leg."
		var leg: Dictionary = router.route(from.x, from.y, lat, lon, true, FINE_CAP)
		if leg.error:
			return _reason(leg.error, true)
		way = leg.points
	else:
		var on_big: PackedFloat64Array = router.snap(from.x, from.y, false)
		if on_big.is_empty():
			return "No road joins this point."
		var cap := COARSE_CAP
		if Route.haversine(from.x, from.y, on_big[0], on_big[1]) > BRIDGE:
			# Off the big roads: small roads to the nearest one first, on the tiles there.
			_load(RidePacks.tile_name(from.x, from.y))
			_load(RidePacks.tile_name(on_big[0], on_big[1]))
			var bridge: Dictionary = router.route(from.x, from.y, on_big[0], on_big[1], true, FINE_CAP)
			if bridge.error:
				return _reason(bridge.error, false)
			way = bridge.points
			cap -= length_of(way)
		var leg: Dictionary = router.route(on_big[0], on_big[1], lat, lon, false, cap)
		if leg.error:
			return _reason(leg.error, false)
		way.append_array((leg.points as PackedFloat64Array).slice(2) if way.size() else leg.points)
	if way.size() < 4:
		return "This point is already the last one."
	legs.append({"fine": fine, "points": way})
	points.append(Vector2(way[way.size() - 2], way[way.size() - 1]))
	return ""


func _reason(error: String, fine: bool) -> String:
	if error == "too_far":
		return "Zoom out to draw a longer leg." if fine else "Too far for one leg: add a point in between."
	return "No road joins this point."


func undo() -> void:
	if not legs.is_empty():
		legs.pop_back()
	if not points.is_empty():
		points.pop_back()


func clear() -> void:
	points.clear()
	legs.clear()


## Every point of the route in order, as [lat, lon, null] for Route.from_points.
func track() -> Array:
	var out := []
	if points.is_empty():
		return out
	out.append([points[0].x, points[0].y, null])
	for leg in legs:
		var p: PackedFloat64Array = leg.points
		for k in range(2, p.size(), 2):
			out.append([p[k], p[k + 1], null])
	return out


## The route as drawn, with heights from the packs; null with fewer than two points.
func to_route(route_name: String) -> Route:
	return Route.from_points(track(), route_name, RidePacks.height_at) if legs.size() > 0 else null


## What the library keeps to open the route again without routing it again.
func layout() -> Dictionary:
	return {"points": points.map(func(p): return [p.x, p.y]), "legs": legs.map(func(l): return {"fine": l.fine, "count": l.points.size() / 2})}


## Restores points and legs from a saved track ([lat, lon] per point) and layout().
func restore(track_points: Array, saved: Dictionary) -> bool:
	clear()
	var at := 0
	for p in saved.get("points", []):
		points.append(Vector2(p[0], p[1]))
	for l in saved.get("legs", []):
		var count := int(l.count)
		if at + count > track_points.size():
			clear()
			return false
		var way := PackedFloat64Array()
		for k in range(at, at + count):
			way.append_array([track_points[k][0], track_points[k][1]])
		legs.append({"fine": bool(l.fine), "points": way})
		at += count - 1
	if points.size() != legs.size() + 1 and not (points.size() <= 1 and legs.is_empty()):
		clear()
		return false
	return true


static func length_of(p: PackedFloat64Array) -> float:
	var total := 0.0
	for k in range(2, p.size(), 2):
		total += Route.haversine(p[k - 2], p[k - 1], p[k], p[k + 1])
	return total
