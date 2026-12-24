class_name RidePacks
## Map packs (.ridepack, native/ridepack/FORMAT.md): checked import, list, delete, credits, and real heights by
## latitude and longitude. A pack is never extracted: entries are read by names built from checked tile names.

const FORMAT := 2  # format 1 packs (no road graphs) still give heights
const MAGIC := "RPH1"
const GRAPH_MAGIC := "RPG2"

static var dir := "user://packs"
static var _packs = null  # cached list(), null when stale
static var _tiles := {}  # Vector2i(lat, lon) of the corner -> {w, h, data: PackedInt32Array}, or null when no pack has it
static var _tile_re: RegEx


## Installed packs: [{id, path, name, size, credits, tiles, format, road_tiles, bounds}], read from their manifests.
static func list() -> Array:
	if _packs == null:
		_packs = []
		for file in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
			if file.ends_with(".ridepack"):
				var path := dir.path_join(file)
				var checked := _manifest(path)
				if checked.ok:
					var m: Dictionary = checked.manifest
					_packs.append({"id": file.get_basename(), "path": path, "name": str(m.name),
						"size": FileAccess.get_size(path), "credits": m.get("credits", []), "tiles": m.tiles,
						"format": int(m.format), "road_tiles": m.get("road_tiles", []), "bounds": m.get("bounds", [])})
	return _packs


## Checks the pack at path, then copies it in, replacing an installed pack of the same name. Returns {ok, message}.
static func import(path: String, file_name: String) -> Dictionary:
	var checked := check(path)
	if not checked.ok:
		return {"ok": false, "message": TranslationServer.translate(checked.message) % file_name}
	var name := str(checked.manifest.name)
	for old in list().filter(func(p): return p.name == name):
		DirAccess.remove_absolute(old.path)
	var id := "pack-%d-%d" % [Time.get_unix_time_from_system(), randi() % 10000]
	DirAccess.make_dir_recursive_absolute(dir)
	var err := DirAccess.copy_absolute(path, dir.path_join(id + ".ridepack"))
	_changed()
	if err != OK:
		return {"ok": false, "message": TranslationServer.translate("Could not save the map pack: %s") % error_string(err)}
	return {"ok": true, "message": TranslationServer.translate("Imported the map pack %s.") % name}


static func delete(id: String) -> void:
	DirAccess.remove_absolute(dir.path_join(id + ".ridepack"))
	_changed()


## The credits of every installed pack, each once.
static func credits() -> Array:
	var all := []
	for p in list():
		for c in p.credits:
			if not str(c) in all:
				all.append(str(c))
	return all


## Whether an installed pack has heights at this point.
static func covers(lat: float, lon: float) -> bool:
	var name := tile_name(lat, lon)
	return list().any(func(p): return name in p.tiles)


## Real height in metres, bilinear on the 90 m grid; NAN where no installed pack has the tile.
static func height_at(lat: float, lon: float) -> float:
	var la := floori(lat)
	var lo := floori(lon)
	var t = _tile(la, lo)
	if t == null:
		return NAN
	var fi: float = (la + 1 - lat) * t.h
	var fj: float = (lon - lo) * t.w
	var i := mini(floori(fi), t.h - 1)
	var j := mini(floori(fj), t.w - 1)
	var a := _sample(la, lo, t, i, j)
	var b := _sample(la, lo, t, i, j + 1)
	var c := _sample(la, lo, t, i + 1, j)
	var d := _sample(la, lo, t, i + 1, j + 1)
	return lerpf(lerpf(a, b, fj - j), lerpf(c, d, fj - j), fi - i)


## Decodes every tile within margin degrees of the route now, so riding never waits on it.
static func preload_route(route: Route, margin := 0.01) -> void:
	for k in range(0, route.lat.size(), 50):
		for dy in [-margin, margin]:
			for dx in [-margin, margin]:
				_tile(floori(route.lat[k] + dy), floori(route.lon[k] + dx))


static func tile_name(lat: float, lon: float) -> String:
	var la := floori(lat)
	var lo := floori(lon)
	return "%s%02d%s%03d" % ["S" if la < 0 else "N", absi(la), "W" if lo < 0 else "E", absi(lo)]


## {ok, message, manifest}. message is an untranslated "%s" format taking the file name.
static func check(path: String) -> Dictionary:
	var checked := _manifest(path)
	if not checked.ok:
		return checked
	var zip := ZIPReader.new()
	zip.open(path)
	var bad := {"ok": false, "message": "%s is not a usable map pack."}
	for name in checked.manifest.tiles:
		if not _header_ok(zip.read_file("heights/%s.bin" % name)):
			zip.close()
			return bad
	if int(checked.manifest.format) >= 2:
		var graphs := ["roads/coarse.bin"]
		for name in checked.manifest.road_tiles:
			graphs.append("roads/%s.bin" % name)
		for graph in graphs:
			if zip.read_file(graph).slice(0, 4).get_string_from_ascii() != GRAPH_MAGIC:
				zip.close()
				return bad
	zip.close()
	return checked


## The pack the route editor draws on: the first installed pack with road graphs (format 2), or {} when none.
## shortcut: one pack at a time; offer a choice if riders ever install several format 2 packs.
static func road_pack() -> Dictionary:
	for p in list():
		if p.format >= 2:
			return p
	return {}


## An entry of an installed pack, read by a name built here from checked tile names; empty when missing.
static func entry(pack: Dictionary, path: String) -> PackedByteArray:
	var zip := ZIPReader.new()
	if zip.open(pack.path) != OK:
		return PackedByteArray()
	var bytes := zip.read_file(path) if path in zip.get_files() else PackedByteArray()
	zip.close()
	return bytes


## The pack's towns.bin: [{name, lat, lon, population, place}], place 0 city, 1 town, 2 village.
static func towns(pack: Dictionary) -> Array:
	var b := entry(pack, "towns.bin")
	var out := []
	if b.size() < 8 or b.slice(0, 4).get_string_from_ascii() != "RPT1":
		return out
	var count := b.decode_u32(4)
	var k := 8
	for _i in count:
		if k + 15 > b.size():
			return []
		var length := b.decode_u16(k + 13)
		if k + 15 + length > b.size():
			return []
		out.append({"lat": b.decode_s32(k) * 1e-6, "lon": b.decode_s32(k + 4) * 1e-6, "population": b.decode_u32(k + 8),
			"place": b[k + 12], "name": b.slice(k + 15, k + 15 + length).get_string_from_utf8()})
		k += 15 + length
	return out


## The relief shading of a heights tile (shade/<tile>.bin, RPS1) as a grey image; null when the pack has none.
static func shade(pack: Dictionary, tile: String) -> Image:
	if not tile in pack.tiles:
		return null
	var b := entry(pack, "shade/%s.bin" % tile)
	if b.size() < 8 or b.slice(0, 4).get_string_from_ascii() != "RPS1":
		return null
	var w := b.decode_u16(4)
	var h := b.decode_u16(6)
	if w == 0 or h == 0 or b.size() != 8 + w * h:
		return null
	return Image.create_from_data(w, h, false, Image.FORMAT_L8, b.slice(8))


## Opens the pack and reads its manifest: format, name and tile names checked, tile entries present.
static func _manifest(path: String) -> Dictionary:
	var bad := {"ok": false, "message": "%s is not a usable map pack."}
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return bad
	var files := zip.get_files()
	var m = JSON.parse_string(zip.read_file("manifest.json").get_string_from_utf8()) if "manifest.json" in files else null
	zip.close()
	if not (m is Dictionary and m.get("format") is float and m.get("name") is String and m.get("tiles") is Array):
		return bad
	if int(m.format) > FORMAT:
		return {"ok": false, "message": "%s needs a newer version of Roulibrr."}
	if _tile_re == null:
		_tile_re = RegEx.create_from_string("^[NS]\\d\\d[EW]\\d\\d\\d$")
	for name in m.tiles:
		if not (name is String and _tile_re.search(name) and "heights/%s.bin" % name in files):
			return bad
	if int(m.format) >= 2:
		if not (m.get("road_tiles") is Array and "roads/coarse.bin" in files):
			return bad
		for name in m.road_tiles:
			if not (name is String and _tile_re.search(name) and "roads/%s.bin" % name in files):
				return bad
	return {"ok": true, "message": "", "manifest": m}


## The decoded tile at this corner, from whichever installed pack has it; null when none does.
static func _tile(la: int, lo: int):
	var key := Vector2i(la, lo)
	if not _tiles.has(key):
		_tiles[key] = null
		var name := tile_name(la, lo)
		for p in list():
			if name in p.tiles:
				var zip := ZIPReader.new()
				if zip.open(p.path) == OK:
					_tiles[key] = _decode(zip.read_file("heights/%s.bin" % name))
					zip.close()
				if _tiles[key] != null:
					break
	return _tiles[key]


## Grid value at row i, column j of tile t, stepping into the tile south or east past its edge (the edge's own
## value when that tile is missing).
static func _sample(la: int, lo: int, t: Dictionary, i: int, j: int) -> float:
	if i >= t.h:
		var south = _tile(la - 1, lo)
		if south != null:  # its width may differ (the grid narrows at 50°)
			return _sample(la - 1, lo, south, 0, j * south.w / t.w)
		i = t.h - 1
	if j >= t.w:
		var east = _tile(la, lo + 1)
		if east != null:
			return east.data[i * east.w]
		j = t.w - 1
	return t.data[i * t.w + j]


static func _header_ok(bytes: PackedByteArray) -> bool:
	if bytes.size() < 8 or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return false
	var w := bytes.decode_u16(4)
	var h := bytes.decode_u16(6)
	return w > 0 and h > 0 and bytes.size() == 8 + 2 * w * h


static func _decode(bytes: PackedByteArray):
	if not _header_ok(bytes):
		return null
	var w := bytes.decode_u16(4)
	var h := bytes.decode_u16(6)
	var data := PackedInt32Array()
	data.resize(w * h)
	var row_start := 0
	var v := 0
	for i in h:
		for j in w:
			var delta := bytes.decode_s16(8 + 2 * (i * w + j))
			if j == 0:
				row_start += delta
				v = row_start
			else:
				v += delta
			data[i * w + j] = v
	return {"w": w, "h": h, "data": data}


static func _changed() -> void:
	_packs = null
	_tiles = {}
