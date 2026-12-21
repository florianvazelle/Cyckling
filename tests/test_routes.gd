extends RefCounted

const DIR := "user://test/routes"
const METRES_PER_DEGREE := Route.EARTH_RADIUS * PI / 180.0


func _gpx(points: Array) -> String:
	var body := ""
	for p in points:
		body += '<trkpt lat="%.8f" lon="%.8f">%s</trkpt>\n' % [p[0], p[1], "" if p[2] == null else "<ele>%s</ele>" % p[2]]
	return '<?xml version="1.0"?><gpx version="1.1"><trk><name>Test climb</name><trkseg>%s</trkseg></trk></gpx>' % body


func _climb(with_ele := true) -> Array:
	var points := []
	for i in 11:  # 1 km due north, 100 m up
		points.append([45.0 + i * 100.0 / METRES_PER_DEGREE, 6.0, i * 10.0 if with_ele else null])
	return points


func test_steady_climb(t) -> void:
	var r := Route.from_gpx(_gpx(_climb()))
	t.check(r.name == "Test climb", "name from GPX")
	t.check(absf(r.distance - 1000.0) < 1.0, "1 km, got %.1f" % r.distance)
	t.check(absf(r.ascent - 100.0) < 0.5, "100 m climbing, got %.2f" % r.ascent)
	t.check(absf(r.grade_at(500.0) - 10.0) < 0.1, "10 %%, got %.2f" % r.grade_at(500.0))
	t.check(r.climbed_at(0.0) == 0.0 and absf(r.climbed_at(500.0) - 50.0) < 2.0, "half the climbing halfway, got %.1f" % r.climbed_at(500.0))
	t.check(absf(r.climbed_at(r.distance) - r.ascent) < 0.01, "all of it at the end")
	var rising := true
	for i in range(1, r.ascent_to.size()):
		rising = rising and r.ascent_to[i] >= r.ascent_to[i - 1]
	t.check(rising, "climbed never goes down")
	t.check(r.position_at(1000.0).z < -999.0 and absf(r.position_at(1000.0).y - 100.0) < 0.5, "north and up, got %s" % r.position_at(1000.0))


func test_no_elevation_is_flat(t) -> void:
	var r := Route.from_gpx(_gpx(_climb(false)))
	t.check(not r.has_elevation and r.ascent == 0.0, "flat with warning flag")


func test_partial_elevation_uses_nearest(t) -> void:
	var points := _climb()
	points[3][2] = null
	var r := Route.from_gpx(_gpx(points))
	t.check(r.has_elevation and absf(r.ascent - 100.0) < 1.0, "filled from nearest, ascent %.1f" % r.ascent)


func test_unusable_files(t) -> void:
	t.check(Route.from_gpx("<gpx></gpx>") == null, "no points")
	t.check(Route.from_gpx("not xml at all") == null, "not a GPX")
	t.check(Route.from_gpx(_gpx([[45.0, 6.0, 0]])) == null, "single point")


func test_grade_clamped(t) -> void:
	var points := [[45.0, 6.0, 0], [45.0 + 100.0 / METRES_PER_DEGREE, 6.0, 80.0], [45.0 + 200.0 / METRES_PER_DEGREE, 6.0, 160.0]]
	var r := Route.from_gpx(_gpx(points))
	t.check(r.grade_at(100.0) == 25.0, "80 %% clamped to 25 %%, got %.1f" % r.grade_at(100.0))


func test_generated_road(t) -> void:
	var r := Route.generated(7)
	t.check(r.pos == Route.generated(7).pos and r.ele == Route.generated(7).ele, "same seed, same road")
	t.check(r.pos != Route.generated(8).pos and r.ele != Route.generated(8).ele, "other seed, other road")
	t.check(r.distance >= 150000.0, "long enough, got %.0f m" % r.distance)
	t.check(r.has_elevation and r.ascent > 1000.0, "rolling, ascent %.0f m" % r.ascent)
	t.check(Array(r.ele).min() > 0.0, "never below sea level, lowest %.0f m" % Array(r.ele).min())
	t.check(absf(r.climbed_at(r.distance) - r.ascent) < 0.5 and r.ascent_to.size() == r.pos.size(), "climbed ends at the ascent, %.2f vs %.2f" % [r.climbed_at(r.distance), r.ascent])
	var forward := true
	var steepest := 0.0
	var jump := 0.0
	var follows := true
	for i in range(1, r.pos.size()):
		forward = forward and r.pos[i].z < r.pos[i - 1].z
		steepest = maxf(steepest, absf(r.grade[i]))
		jump = maxf(jump, absf(r.grade[i] - r.grade[i - 1]))
		follows = follows and is_equal_approx(r.pos[i].y, r.ele[i] - r.ele[0])
	t.check(follows, "the 3D road follows the elevation")
	t.check(steepest > 4.0 and steepest < 9.0, "realistic grades, steepest %.1f %%" % steepest)
	t.check(jump < 0.5, "no grade spikes, biggest change %.2f %% in 10 m" % jump)
	t.check(Array(r.ele).max() - Array(r.ele).min() < Areas.MOUNTAIN_HEIGHT, "rolling, not mountains")
	t.check(forward, "always moves forward")
	var gap := 20  # 200 m along the road
	var closest := INF
	for i in range(0, r.pos.size(), 5):
		for j in range(i + gap, mini(i + 200, r.pos.size()), 5):
			closest = minf(closest, r.pos[i].distance_to(r.pos[j]))
	t.check(closest > 20.0, "no part within 20 m of another 200 m away, closest %.1f m" % closest)


func test_bundled_routes(t) -> void:
	var routes := RouteLibrary.list().filter(func(e): return e.bundled)
	t.check(routes.size() >= 3, "at least 3 bundled routes")
	for e in routes:
		t.check(e.distance > 5000.0 and e.ascent > 10.0, "%s: %.1f km, %d m" % [e.name, e.distance / 1000.0, e.ascent])
	var alpe: Array = routes.filter(func(e): return e.id == "alpe-dhuez")
	t.check(alpe.size() == 1 and alpe[0].ascent > 1000.0, "Alpe d'Huez climbs over 1000 m")


## The rider and the camera turn with direction_at, so it must not jump where samples meet (it did by up to 100° here).
func test_heading_smooth_across_samples(t) -> void:
	var r := RouteLibrary.load_route("alpe-dhuez")
	var worst := 0.0
	for i in range(1, r.pos.size() - 1):
		worst = maxf(worst, r.direction_at(i * r.step - 0.01).angle_to(r.direction_at(i * r.step + 0.01)))
	t.check(rad_to_deg(worst) < 1.0, "heading jumps by %.1f° at a sample" % rad_to_deg(worst))


func test_import_survives_reload(t) -> void:
	t.clean(DIR)
	RouteLibrary.import_dir = DIR
	var result := RouteLibrary.import_gpx(_gpx(_climb(false)), "my-climb.gpx")
	t.check(result.ok and result.message.contains("no elevation"), "imported with warning: %s" % result.message)
	var mine := RouteLibrary.list().filter(func(e): return e.id == result.id)
	t.check(mine.size() == 1 and mine[0].name == "Test climb", "listed")
	t.check(RouteLibrary.load_route(result.id).distance > 999.0, "loads back")
	t.check(not RouteLibrary.import_gpx("<gpx/>", "bad.gpx").ok, "unusable file refused")
	RouteLibrary.delete(result.id)
	t.check(RouteLibrary.list().filter(func(e): return e.id == result.id).is_empty(), "deleted")


func test_physics_step(t) -> void:
	var flat := 0.0
	var climb := 0.0
	var seconds_to_90 := 0.0
	var v := 0.0
	for i in 6000:  # 0.05 s steps, 300 s
		flat = RidePhysics.step(flat, 200, 84, 0.0, 0.05)
		climb = RidePhysics.step(climb, 200, 84, 8.0, 0.05)
		v = RidePhysics.step(v, 300, 84, 0.0, 0.05)
		if seconds_to_90 == 0.0 and v >= 0.9 * RidePhysics.steady_speed(300, 84):
			seconds_to_90 = i * 0.05
	t.check(climb < flat / 2.0, "8 %% below half the flat speed: %.2f vs %.2f" % [climb, flat])
	t.check(absf(flat - RidePhysics.steady_speed(200, 84)) < 0.05, "settles at steady speed")
	t.check(seconds_to_90 > 3.0, "0→300 W takes several seconds to reach 90 %%, took %.1f s" % seconds_to_90)


func test_gpx_export(t) -> void:
	var ride := RideRecorder.new_ride(1796144700, 200)
	for i in 30:
		RideRecorder.append_sample(ride, {"t": i, "power": 200, "cadence": 90, "speed": 8.0, "hr": null, "lat": 45.0 + i * 0.0001, "lon": 6.0, "alt": 700.0})
	ride.elapsed = 30
	var parser := XMLParser.new()
	t.check(parser.open_buffer(GpxWriter.encode(ride)) == OK, "XML opens")
	var points := 0
	var ok := true
	while true:
		var err := parser.read()
		if err == ERR_FILE_EOF:
			break
		if err != OK:
			ok = false
			break
		if parser.get_node_type() == XMLParser.NODE_ELEMENT and parser.get_node_name() == "trkpt":
			points += 1
	t.check(ok and points == 30, "30 track points, got %d" % points)
	t.check(Route.from_gpx(GpxWriter.encode(ride).get_string_from_utf8()).distance > 300.0, "readable as a route")
	t.check(ActivityExport.file_name(1796144700, 60, "gpx") == "ride-2026-12-01-1805.gpx", ".gpx name")
	var indoor := RideRecorder.new_ride(1796144700, 200)
	t.check(not GpxWriter.has_positions(indoor), "no GPX for rides without positions")


## A route due north with a point every 100 m; profile(d) gives the elevation at d metres.
func _profile_route(length_m: float, profile: Callable) -> Route:
	var points := []
	for i in int(length_m / 100.0) + 1:
		points.append([45.0 + i * 100.0 / METRES_PER_DEGREE, 6.0, profile.call(i * 100.0)])
	return Route.from_points(points, "Profile")


func test_climbs(t) -> void:
	var steady := _profile_route(7000.0, func(d): return clampf(d - 2000.0, 0.0, 3000.0) * 0.06).climbs()
	t.check(steady.size() == 1, "one climb on 2 km flat, 3 km at 6 %%, 2 km flat, got %d" % steady.size())
	if steady.size() == 1:
		var c: Dictionary = steady[0]
		t.check(absf(c.start - 2000.0) < 150.0 and absf(c.end - c.start - 3000.0) < 300.0 and absf(c.gain - 180.0) < 10.0,
			"near 2 km, ~3 km, ~180 m, got %s" % c)
	var ramp := _profile_route(3000.0, func(d): return clampf(d - 1000.0, 0.0, 300.0) / 15.0)
	t.check(ramp.climbs().is_empty(), "20 m over 300 m is no climb")
	# 2 km at 6 %, a 5 m dip, then 2 km at 6 %
	var dipped := _profile_route(6000.0, func(d): return clampf(d, 0.0, 2000.0) * 0.06 - clampf(d - 2000.0, 0.0, 500.0) * 0.01 \
		+ clampf(d - 2500.0, 0.0, 2000.0) * 0.06).climbs()
	t.check(dipped.size() == 1 and dipped[0].gain > 230.0, "a 5 m dip doesn't split the climb, got %s" % [dipped])
	t.check(Route.generated(3).climbs().all(func(c): return c.gain < Areas.MOUNTAIN_CLIMB_GAIN), "generated road has no big climbs")
	t.check(Route.from_gpx(_gpx(_climb(false))).climbs().is_empty(), "no elevation, no climbs")
	for id in ["alpe-dhuez", "mont-ventoux"]:
		var big := RouteLibrary.load_route(id).climbs().filter(func(c): return c.gain > 1000.0)
		t.check(big.size() >= 1, "%s has a climb over 1000 m" % id)


func test_sprints(t) -> void:
	var flat := _profile_route(23000.0, func(_d): return 0.0)
	var ok := true
	for seed in 50:
		var s := flat.sprints(seed)
		ok = ok and s.size() == 4
		for i in s.size():
			ok = ok and s[i].length in [200, 300, 500] and s[i].start >= 1000.0 and s[i].end <= flat.distance - 500.0 \
				and is_equal_approx(s[i].end - s[i].start, s[i].length)
			if i > 0:
				ok = ok and s[i].start - s[i - 1].end >= 1000.0
	t.check(ok, "23 km flat: 4 sprints of 200/300/500 m, after 1 km, 500 m before the end, 1 km apart, for 50 seeds")
	t.check(flat.sprints(9) == flat.sprints(9), "same seed, same sprints")
	t.check(flat.sprints(9) != flat.sprints(10), "other seed, other sprints")
	t.check(_profile_route(4000.0, func(_d): return 0.0).sprints(1).is_empty(), "4 km route has no sprints")
	var hilly := _profile_route(23000.0, func(d): return clampf(d - 6000.0, 0.0, 3000.0) * 0.06)
	var c: Dictionary = hilly.climbs()[0]
	var clear := true
	for seed in 50:
		clear = clear and hilly.sprints(seed).all(func(s): return s.end < c.start or s.start > c.end)
	t.check(clear, "no sprint overlaps the 6–9 km climb")


## The sprint rival rides at 150 % FTP with the rider's physics: matching that power keeps level, easing off loses.
func test_sprint_rival(t) -> void:
	var start := RidePhysics.steady_speed(200, 84)
	var rider := [start, 0.0]  # speed, distance
	var rival := [start, 0.0]
	var easy := [start, 0.0]
	var widest := 0.0
	while rival[1] < 300.0:
		for body in [[rider, 375], [rival, 1.5 * 250], [easy, 150]]:
			body[0][0] = RidePhysics.step(body[0][0], body[1], 84, 0.0, 0.05)
			body[0][1] += body[0][0] * 0.05
		widest = maxf(widest, absf(rider[1] - rival[1]))
	t.check(widest < 3.0, "375 W vs a 250 W FTP rival stays within 3 m, widest %.1f" % widest)
	t.check(easy[1] < rival[1] - 10.0, "150 W loses, %.0f m behind" % (rival[1] - easy[1]))


func test_climb_bests(t) -> void:
	ClimbBests.dir = "user://test/climbs"
	t.clean(ClimbBests.dir)
	t.check(ClimbBests.best("Col@12") == -1, "no best yet")
	t.check(ClimbBests.record("Col@12", 1100) == {"best": 1100, "new_best": true}, "first time is a new best")
	t.check(ClimbBests.record("Col@12", 1200) == {"best": 1100, "new_best": false}, "slower keeps the best")
	t.check(ClimbBests.record("Col@12", 1025) == {"best": 1025, "new_best": true}, "faster replaces it")
	t.check(JsonFile.read(ClimbBests.dir.path_join("climbs.json")) == {"Col@12": 1025.0}, "on disk")
	t.check(ClimbBests.best("Col@12") == 1025, "read back from disk")
	t.check(ClimbBests.record("200", 14, "sprints.json") == {"best": 14, "new_best": true}, "first sprint is a new best")
	t.check(ClimbBests.record("200", 17, "sprints.json") == {"best": 14, "new_best": false}, "slower sprint keeps the best")
	t.check(ClimbBests.best("200", "sprints.json") == 14 and ClimbBests.best("200") == -1, "sprint bests apart from climbs")
	t.check(JsonFile.read(ClimbBests.dir.path_join("climbs.json")) == {"Col@12": 1025.0}, "climbs.json untouched")
	ClimbBests.dir = "user://"


## Stretches of one area as [area, chunk count].
static func _stretches(areas: Array[String]) -> Array:
	var out := []
	for area in areas:
		if out and out.back()[0] == area:
			out.back()[1] += 1
		else:
			out.append([area, 1])
	return out


func test_areas(t) -> void:
	var flat := _profile_route(40000.0, func(_d): return 100.0)
	t.check(Areas.along(flat) == Areas.along(_profile_route(40000.0, func(_d): return 100.0)), "same route, same areas")
	var stretches := _stretches(Areas.along(flat))
	t.check(stretches.size() >= 7, "40 km flat has at least 7 stretches, got %s" % [stretches])
	for k in stretches.size():
		var s: Array = stretches[k]
		var most := 18 if k == stretches.size() - 1 else 12  # the last takes a leftover under 3 km
		t.check(s[0] in Areas.LOWLAND and s[1] >= 6 and s[1] <= most, "stretch %d is %s" % [k, s])
	# 5 km flat, a 9 km climb of 700 m, 5 km flat on top
	var alpine := _profile_route(19000.0, func(d): return clampf(d - 5000.0, 0.0, 9000.0) * 700.0 / 9000.0)
	var areas := Areas.along(alpine)
	for c in range(12, 26):  # 6 to 13 km, well inside the climb
		t.check(areas[c] == "mountain", "chunk %d on the climb is mountain, got %s" % [c, areas[c]])
	t.check(areas[0] != "mountain", "the flat start is not mountain")
	t.check(not Areas.along(Route.generated(4)).has("mountain"), "the generated road has no mountain")
	var no_ele := Route.from_gpx(_gpx(_climb(false)))
	t.check(not Areas.along(no_ele).has("mountain"), "no elevation, no mountain")
	var bumpy := _profile_route(12000.0, func(d): return 40.0 * sin(d / 800.0))
	t.check(not Areas.along(bumpy).has("mountain"), "rolling within 80 m is not mountain")


func test_villages(t) -> void:
	var flat := _profile_route(30000.0, func(_d): return 100.0)
	var villages := Areas.villages(flat)
	t.check(villages == Areas.villages(_profile_route(30000.0, func(_d): return 100.0)), "same route, same villages")
	t.check(villages.size() >= 1, "a flat 30 km route has a village")
	for k in villages.size():
		var v: Dictionary = villages[k]
		t.check(v.end - v.start >= 30 and v.end - v.start <= 50, "village %d is %d samples long" % [k, v.end - v.start])
		if k > 0:
			t.check(v.start - villages[k - 1].end >= 500, "villages %d and %d are under 5 km apart" % [k - 1, k])
	var alpine := _profile_route(40000.0, func(d): return clampf(d - 5000.0, 0.0, 20000.0) * 1500.0 / 20000.0)
	var areas := Areas.along(alpine)
	for v in Areas.villages(alpine):
		for i in range(v.start, v.end + 1):
			t.check(areas[i / Areas.CHUNK_SAMPLES] != "mountain", "a village at sample %d is on the mountain" % i)


func test_area_blend(t) -> void:
	var areas: Array[String] = ["forest", "forest", "fields", "fields"]
	var n := Areas.CHUNK_SAMPLES
	t.check(Areas.blend(areas, 10).t == 0.0, "inside a stretch nothing blends")
	var mid := Areas.blend(areas, n + n / 2)
	t.check(mid.a == "forest" and mid.b == "fields" and is_equal_approx(mid.t, 0.5), "halfway through the transition chunk")
	var start := Areas.blend(areas, 2 * n)
	t.check(start.a == "fields" and start.t == 0.0, "the next stretch starts unblended")
	t.check(is_equal_approx(Areas.hill(areas, 2 * n - 1), lerpf(1.0, 0.6, (n - 1.0) / n)), "hill eases toward the next area")
	t.check(Areas.ground(areas, "r", 10, 1.0, true) == Areas.DEFS.forest.ground, "forest has no bands")
	var bands := {}
	for i in range(2 * n, 4 * n):
		bands[Areas.ground(areas, "r", i, 1.0, true)] = true
	t.check(bands.size() >= 2, "fields show more than one band colour")
	t.check(Areas.ground(areas, "r", 3 * n, 1.0, false) == Areas.DEFS.fields.ground, "no bands next to the road")


func test_grade_readout_modes(t) -> void:
	var modes := [8.9, 0.04, -0.04, -0.1, -6.0].map(func(g): return HudFormat.grade_mode(g))
	t.check(modes == ["up", "flat", "flat", "down", "down"], "up, flat, flat, down, down, got %s" % [modes])


func test_grade_colours_readable(t) -> void:
	var colours := [-6.0, -0.1, 4.0, 8.9, 12.0].map(func(g): return HudFormat.grade_text_colour(g))
	t.check(colours[0] == WorkoutGraph.ZONES[1][1] and colours[1] == WorkoutGraph.ZONES[2][1], "blue downhill, green on a gentle descent")
	t.check(colours[2] == WorkoutGraph.ZONES[3][1] and colours[3] == WorkoutGraph.ZONES[4][1] and colours[4] == UI.C.error, "yellow, orange, red")
	for c in colours:
		t.check(_contrast(c, UI.C.panel) >= 4.5, "%s on the HUD panel is %.2f:1" % [c.to_html(false), _contrast(c, UI.C.panel)])


## WCAG contrast ratio between two opaque colours.
func _contrast(a: Color, b: Color) -> float:
	var lum := func(c: Color) -> float:
		var l := c.srgb_to_linear()
		return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var la: float = lum.call(a)
	var lb: float = lum.call(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
