extends RefCounted
## Map packs: import checks, real heights, GPX elevation from a pack, and the real ground beside the road.
## tests/fixtures/tiny.ridepack is written by `just ridepack fixture`: one 120x120 tile at N45E006 whose heights are
## 500 + 10·column − 5·row, so 500 + 1200·(lon − 6) − 600·(46 − lat) anywhere inside it.

const DIR := "user://test/packs"
const SCRATCH := "user://test/pack-files"
const FIXTURE := "res://tests/fixtures/tiny.ridepack"
const TerrainTests := preload("res://tests/test_terrain.gd")


static func ramp(lat: float, lon: float) -> float:
	return 500.0 + 1200.0 * (lon - 6.0) - 600.0 * (46.0 - lat)


func _install(t) -> void:
	t.clean(DIR)
	RidePacks.dir = DIR
	RidePacks._changed()
	t.check(RidePacks.import(ProjectSettings.globalize_path(FIXTURE), "tiny.ridepack").ok, "fixture imports")


func _uninstall() -> void:
	RidePacks.dir = "user://test/no-packs"
	RidePacks._changed()


## A zip with these entries, as name -> bytes or text.
func _zip(name: String, entries: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var path := ProjectSettings.globalize_path(SCRATCH.path_join(name))
	var zip := ZIPPacker.new()
	zip.open(path)
	for entry in entries:
		zip.start_file(entry)
		zip.write_file(entries[entry] if entries[entry] is PackedByteArray else str(entries[entry]).to_utf8_buffer())
		zip.close_file()
	zip.close()
	return path


func _tile(w: int, h: int, short := false) -> PackedByteArray:
	var b := "RPH1".to_ascii_buffer()
	b.resize(8 + 2 * w * h - (1 if short else 0))
	b.encode_u16(4, w)
	b.encode_u16(6, h)
	return b


func test_import_list_credits_delete(t) -> void:
	_install(t)
	var packs := RidePacks.list()
	t.check(packs.size() == 1 and packs[0].name == "Test pack", "listed: %s" % [packs])
	var credits := " ".join(RidePacks.credits())
	t.check(credits.contains("OpenStreetMap") and credits.contains("Copernicus"), "credits: %s" % credits)
	t.check(RidePacks.covers(45.5, 6.5) and not RidePacks.covers(44.5, 6.5), "covers its tile only")
	t.check(RidePacks.import(ProjectSettings.globalize_path(FIXTURE), "again.ridepack").ok and RidePacks.list().size() == 1,
		"importing a pack of the same name replaces it")
	RidePacks.delete(RidePacks.list()[0].id)
	t.check(RidePacks.list().is_empty() and is_nan(RidePacks.height_at(45.5, 6.5)), "deleted, no heights left")
	_uninstall()


func test_bad_packs_refused(t) -> void:
	t.clean(DIR)
	t.clean(SCRATCH)
	RidePacks.dir = DIR
	RidePacks._changed()
	var good_manifest := JSON.stringify({"format": 1, "name": "X", "tiles": ["N45E006"], "credits": []})
	var text_file := ProjectSettings.globalize_path(SCRATCH.path_join("text.ridepack"))
	var f := FileAccess.open(text_file, FileAccess.WRITE)
	f.store_string("not a zip")
	f.close()
	var cases := {
		"not a zip": [text_file, "not a usable"],
		"no manifest": [_zip("a.ridepack", {"heights/N45E006.bin": _tile(4, 4)}), "not a usable"],
		"newer format": [_zip("b.ridepack", {"manifest.json": JSON.stringify({"format": 2, "name": "X", "tiles": []})}), "newer version"],
		"climbing tile name": [_zip("c.ridepack", {"manifest.json": JSON.stringify({"format": 1, "name": "X", "tiles": ["../x"]}), "heights/../x.bin": _tile(4, 4)}), "not a usable"],
		"short tile": [_zip("d.ridepack", {"manifest.json": good_manifest, "heights/N45E006.bin": _tile(4, 4, true)}), "not a usable"],
		"missing tile": [_zip("e.ridepack", {"manifest.json": good_manifest}), "not a usable"],
	}
	for what in cases:
		var result := RidePacks.import(cases[what][0], "bad.ridepack")
		t.check(not result.ok and result.message.contains(cases[what][1]) and result.message.contains("bad.ridepack"), "%s refused: %s" % [what, result.message])
	t.check(DirAccess.get_files_at(DIR).is_empty(), "nothing kept: %s" % [DirAccess.get_files_at(DIR)])
	var extra := _zip("f.ridepack", {"manifest.json": good_manifest, "heights/N45E006.bin": _tile(4, 4), "../evil.txt": "x"})
	t.check(RidePacks.import(extra, "extra.ridepack").ok, "an unexpected entry is ignored, not fatal")
	t.check(not FileAccess.file_exists("user://test/evil.txt") and not FileAccess.file_exists("user://evil.txt"), "and never written out")
	_uninstall()


func test_heights(t) -> void:
	_install(t)
	t.check(absf(RidePacks.height_at(45.5, 6.5) - 800.0) < 0.01, "grid point: %.2f" % RidePacks.height_at(45.5, 6.5))
	var worst := 0.0
	for k in 50:
		var lat := 45.05 + 0.017 * k
		var lon := 6.02 + 0.0191 * k
		worst = maxf(worst, absf(RidePacks.height_at(lat, lon) - ramp(lat, lon)))
	t.check(worst < 0.01, "between grid points, off by %.3f m" % worst)
	t.check(is_nan(RidePacks.height_at(44.5, 6.5)) and is_nan(RidePacks.height_at(45.5, 7.5)), "NAN outside the pack")
	_uninstall()


## 1.6 km due east at 45.5°N with no elevation: the ramp gives about 24 m of climbing.
func _east_gpx(lat := 45.5, ele = null) -> String:
	var body := ""
	for k in 21:
		var lon := 6.3 + 0.001 * k
		var e := "" if ele == null else "<ele>%.2f</ele>" % (ramp(lat, lon) + ele)
		body += '<trkpt lat="%.6f" lon="%.6f">%s</trkpt>\n' % [lat, lon, e]
	return '<?xml version="1.0"?><gpx version="1.1"><trk><name>East</name><trkseg>%s</trkseg></trk></gpx>' % body


func test_gpx_elevation_from_pack(t) -> void:
	_install(t)
	t.clean("user://test/pack-routes")
	RouteLibrary.import_dir = "user://test/pack-routes"
	var inside := RouteLibrary.import_gpx(_east_gpx(), "east.gpx")
	t.check(inside.ok and inside.message.contains("map pack") and not inside.message.contains("no elevation"), inside.message)
	var entry: Dictionary = RouteLibrary.list().filter(func(e): return e.id == inside.id)[0]
	t.check(absf(entry.ascent - 24.0) < 2.0 and entry.real_terrain, "real climbing %.1f m, real terrain %s" % [entry.ascent, entry.real_terrain])
	var outside := RouteLibrary.import_gpx(_east_gpx(44.5), "south.gpx")
	t.check(outside.message.contains("no elevation"), "outside the pack it stays flat: %s" % outside.message)
	RidePacks.delete(RidePacks.list()[0].id)
	var flat := RouteLibrary.load_route(inside.id)
	t.check(flat.elevation_source == "none" and flat.ascent == 0.0, "flat again once the pack is gone")
	t.check(not RouteLibrary.list().filter(func(e): return e.id == inside.id)[0].real_terrain, "no longer real terrain")
	_install(t)
	t.check(RouteLibrary.load_route(inside.id).elevation_source == "pack", "a pack installed later fills it")
	_uninstall()


func test_real_ground(t) -> void:
	_install(t)
	# A GPX 15 m above the pack's heights all along: the ground must still meet the road.
	var route := Route.from_gpx(_east_gpx(45.5, 15.0))
	var areas := TerrainTests.areas_of(route, "fields")
	var procedural := []
	_uninstall()
	var plain := Route.from_gpx(_east_gpx(45.5, 15.0))  # a new route object, so Terrain prepares it without packs
	for i in [20, 80, 140]:
		procedural.append([Terrain.height(plain, areas, i, 3.0), Terrain.height(plain, areas, i, 4.5)])
	_install(t)
	for k in 3:
		var i: int = [20, 80, 140][k]
		t.check(Terrain.height(route, areas, i, 3.6) == 0.0, "shoulder at road level at %d" % i)
		t.check(absf(Terrain.height(route, areas, i, 4.5) - procedural[k][1]) < 0.001, "ditch unchanged at %d" % i)
		var at := Scenery.point(route, i, 62.0)
		var lat := route.lat[0] - at.z / (Route.EARTH_RADIUS * PI / 180.0)
		var expect := ramp(lat, route.lon[i]) - ramp(route.lat[i], route.lon[i])  # 62 m south of the road, about -0.3 m
		var got := Terrain.height(route, areas, i, 62.0)
		t.check(absf(got - expect) <= Terrain.DETAIL + 0.5, "62 m out follows the pack at %d: %.2f, expected %.2f" % [i, got, expect])
	_uninstall()


## Where the route leaves the pack, the ground eases back to procedural without a step.
func test_leaving_the_pack(t) -> void:
	_install(t)
	var body := ""
	for k in 61:  # 45.97 to 46.03°N at 6.5°E: leaves the tile to the north
		body += '<trkpt lat="%.6f" lon="6.5"><ele>%.1f</ele></trkpt>\n' % [45.97 + 0.001 * k, ramp(minf(45.97 + 0.001 * k, 46.0), 6.5)]
	var gpx := '<?xml version="1.0"?><gpx><trk><trkseg>%s</trkseg></trk></gpx>' % body
	var route := Route.from_gpx(gpx)
	var areas := TerrainTests.areas_of(route, "fields")
	var real := []
	for i in route.pos.size():
		real.append(Terrain.height(route, areas, i, 62.0))
	_uninstall()
	var plain := Route.from_gpx(gpx)
	# Procedural ground alone steps by over 2 m between samples this far out: the blend may add at most 1 m to that.
	var worst := 0.0
	var worst_plain := 0.0
	for i in range(1, plain.pos.size()):
		worst = maxf(worst, absf(real[i] - real[i - 1]))
		worst_plain = maxf(worst_plain, absf(Terrain.height(plain, areas, i, 62.0) - Terrain.height(plain, areas, i - 1, 62.0)))
	t.check(worst < worst_plain + 1.0, "largest step %.2f m, procedural alone %.2f m" % [worst, worst_plain])


## Past the strip the far ground is the pack's real ground; under the strip it sinks out of sight.
func test_far_ground(t) -> void:
	_install(t)
	var route := Route.from_gpx(_east_gpx(45.5, 15.0))  # 15 m above the pack, as in test_real_ground
	var areas := TerrainTests.areas_of(route, "fields")
	var far_worst := 0.0
	var far_count := 0
	var near_highest := -INF
	for key in FarGround.keys_near(route.pos[route.pos.size() / 2], 1200.0):
		var tile := FarGround.build(route, areas, key, null)
		if tile == null:
			continue
		for v: Vector3 in tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var real := Terrain.pack_height(route, v)
			if is_nan(real):
				continue
			var gap := INF
			for p in route.pos:
				gap = minf(gap, Vector2(p.x - v.x, p.z - v.z).length())
			real += Terrain.real_base(route, 0)
			if gap > Terrain.NEAR + 20.0:
				far_worst = maxf(far_worst, absf(v.y - real))
				far_count += 1
			elif gap < FarGround.RISE_FROM:
				near_highest = maxf(near_highest, v.y - real)
		tile.free()
	t.check(far_count > 100 and far_worst < 0.5, "far ground on the pack: %d points, worst %.2f m off" % [far_count, far_worst])
	t.check(near_highest <= -FarGround.SINK + 0.5, "under the strip it sinks: highest %.2f m from the real ground" % near_highest)
	_uninstall()
