extends RefCounted
## The route editor's model on tests/fixtures/tiny.ridepack (see test_ride_packs.gd): a secondary road along 45.5°N
## from 6.2 to 6.8°E, and a track from 45.3°N joining it at 6.5°E.

const PackTests := preload("res://tests/test_ride_packs.gd")
const ROUTES := "user://test/drawn-routes"
const WHOLE := [45.0, 6.0, 46.0, 7.0]  # one tile: zoomed in
const FRANCE := [42.0, -2.0, 51.0, 8.0]  # zoomed out


func _draft(t):
	if not ClassDB.class_exists("RoadRouter"):
		t.check(OS.has_feature("web"), "the RoadRouter extension is loaded")
		return null
	PackTests.new()._install(t)
	var d := RouteDraft.new()
	t.check(RouteDraft.available() and d.open(), "opens on the fixture pack")
	return d


func test_levels_and_legs(t) -> void:
	var d: RouteDraft = _draft(t)
	if d == null:
		return
	t.check(not d.set_view(FRANCE) and d.router.loaded_tiles().is_empty(), "zoomed out: no tile loaded")
	t.check(d.add(45.51, 6.3, false) == "" and d.points[0].is_equal_approx(Vector2(45.5, 6.3)), "first point snapped to the road")
	t.check(d.add(45.49, 6.7, false) == "", "a big-road leg")
	var route := d.to_route("Test")
	t.check(absf(route.distance - 31200.0) < 300.0, "along the road: %.0f m" % route.distance)
	t.check(route.ascent > 400.0, "with the pack's heights: %.0f m climbed" % route.ascent)  # the ramp rises 1200 m a degree east
	d.undo()
	t.check(d.points.size() == 1 and d.legs.is_empty() and d.to_route("Test") == null, "undo takes the leg away")
	t.check(d.add(45.5, 6.3, false) != "", "the same point again is refused")
	d.clear()

	t.check(d.set_view(WHOLE) and d.router.loaded_tiles() == PackedStringArray(["N45E006"]), "zoomed in: the tile loads")
	t.check(d.add(45.3, 6.5, true) == "", "a point on the track")
	t.check(d.add(45.5, 6.7, true) == "", "up the track, then along the road")
	t.check(d.track().size() == 3, "via the junction: %s" % [d.track()])
	t.check(d.add(44.5, 6.5, true) == "Zoom out to draw a longer leg.", "outside the tiles in view")
	d.undo()

	t.check(not d.set_view(FRANCE), "zoomed out again")
	t.check(d.legs.size() == 0 and d.points.size() == 1, "the first point kept")
	t.check(d.add(45.5, 6.7, false) == "", "a big-road leg from a point on the track")
	var via: Array = d.track().map(func(p): return Vector2(p[0], p[1]))
	t.check(via.any(func(p): return p.is_equal_approx(Vector2(45.5, 6.5))), "bridged by the track to the road: %s" % [via])
	t.check(d.legs[0].fine == false, "the leg keeps its level")
	PackTests.new()._uninstall()


func test_save_reopen_and_lose_the_pack(t) -> void:
	var d: RouteDraft = _draft(t)
	if d == null:
		return
	t.clean(ROUTES)
	RouteLibrary.import_dir = ROUTES
	d.set_view(WHOLE)
	d.add(45.3, 6.5, true)
	t.check(not RouteLibrary.save_drawn("", "One point", d).ok, "one point is not a route")
	d.add(45.5, 6.7, true)
	d.set_view(FRANCE)
	d.add(45.5, 6.3, false)
	var saved := RouteLibrary.save_drawn("", "Round the junction", d)
	t.check(saved.ok and saved.id.begins_with("drawn-"), "saved: %s" % [saved])
	var entry: Dictionary = RouteLibrary.list().filter(func(e): return e.id == saved.id)[0]
	t.check(entry.name == "Round the junction" and entry.has("drawn") and entry.real_terrain and entry.has_elevation,
		"listed as drawn, on real terrain: %s" % [entry])
	var again := RouteDraft.new()
	again.open()
	var back := RouteLibrary.drawn(saved.id)
	t.check(again.restore(back.track, back.layout) and again.points == d.points and again.legs.size() == 2
		and again.legs[1].fine == false and again.track().size() == d.track().size(), "reopens with its points and legs")
	again.add(45.5, 6.2, false)
	t.check(RouteLibrary.save_drawn(saved.id, "Longer", again).ok and RouteLibrary.list().filter(func(e): return e.id == saved.id).size() == 1,
		"saving over it keeps one entry")
	t.check(RouteLibrary.load_route(saved.id).distance > d.to_route("x").distance + 7000.0, "now longer")
	PackTests.new()._uninstall()
	var flat := RouteLibrary.load_route(saved.id)
	t.check(flat != null and flat.elevation_source == "none", "with no pack it rides flat")
	t.check(not RouteDraft.available(), "and can't be drawn on")
	RouteLibrary.delete(saved.id)
	t.check(RouteLibrary.drawn(saved.id).is_empty(), "deleted")
