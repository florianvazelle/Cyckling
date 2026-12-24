class_name RouteLibrary
## Bundled routes (res://data/routes) and imported routes (user://routes, summarised in index.json).

const BUNDLED_DIR := "res://data/routes"
const CREDIT := "Bundled routes © OpenStreetMap contributors (ODbL), routed with BRouter, elevation from SRTM."

static var import_dir := "user://routes"
## The route for the next free ride, or null.
static var selected: Route = null
## Its id, remembered so an interrupted ride can continue on it; "" for a generated road.
static var selected_id := ""
static var _bundled := []


## Each entry says whether a map pack covers its start (real_terrain), checked now so packs added later count.
static func list() -> Array:
	if _bundled.is_empty():
		for file in DirAccess.get_files_at(BUNDLED_DIR):
			if file.ends_with(".gpx"):
				var route := Route.from_gpx(FileAccess.get_file_as_string(BUNDLED_DIR.path_join(file)))
				if route:
					_bundled.append(_summary(file.get_basename(), route, true))
	var all := _bundled + _index()
	for e in all:
		e.real_terrain = e.has("start") and RidePacks.covers(e.start[0], e.start[1])
	return all


## Elevation missing from the GPX comes from the map packs, and their tiles along the route are read now.
static func load_route(id: String) -> Route:
	var dir := import_dir if id.begins_with("import-") or id.begins_with("drawn-") else BUNDLED_DIR
	return load_file(dir.path_join(id + ".gpx"))


static func load_file(path: String) -> Route:
	var route := Route.from_gpx(FileAccess.get_file_as_string(path), path.get_file().get_basename(), RidePacks.height_at)
	if route:
		RidePacks.preload_route(route)
	return route


## Returns {ok, message, id}. The GPX text is kept as-is so it can be re-processed later.
static func import_gpx(text: String, file_name: String) -> Dictionary:
	var route := Route.from_gpx(text, file_name.get_basename(), RidePacks.height_at)
	if route == null:
		return {"ok": false, "message": TranslationServer.translate("%s has no usable track or route points.") % file_name}
	var id := "import-%d-%d" % [Time.get_unix_time_from_system(), randi() % 10000]
	DirAccess.make_dir_recursive_absolute(import_dir)
	var file := FileAccess.open(import_dir.path_join(id + ".gpx"), FileAccess.WRITE)
	if file == null or not file.store_string(text):
		return {"ok": false, "message": TranslationServer.translate("Could not save the route: %s") % error_string(FileAccess.get_open_error())}
	file.close()
	var index := _index()
	index.append(_summary(id, route, false))
	JsonFile.write(import_dir.path_join("index.json"), index)
	var warning := ""
	if route.elevation_source == "pack":
		warning = " " + TranslationServer.translate("Its elevation comes from the map pack.")
	elif not route.has_elevation:
		warning = " " + TranslationServer.translate("It has no elevation data, so it will be ridden flat.")
	return {"ok": true, "message": TranslationServer.translate("Imported %s.%s") % [route.name, warning], "id": id}


## Saves a route drawn in the route editor, over id when it is one, as a GPX with no elevation (it comes from the
## map pack each time the route loads) and its points in the index. Returns {ok, message, id}.
static func save_drawn(id: String, route_name: String, draft: RouteDraft) -> Dictionary:
	var route := draft.to_route(route_name)
	if route == null:
		return {"ok": false, "message": TranslationServer.translate("A route needs at least two points."), "id": id}
	if id == "":
		id = "drawn-%d-%d" % [Time.get_unix_time_from_system(), randi() % 10000]
	var body := PackedStringArray()
	for p in draft.track():
		body.append('<trkpt lat="%.7f" lon="%.7f"/>' % [p[0], p[1]])
	var text := '<?xml version="1.0" encoding="UTF-8"?>\n<gpx version="1.1" creator="Roulibrr"><trk><name>%s</name><trkseg>\n%s\n</trkseg></trk></gpx>\n' % [
		route_name.xml_escape(), "\n".join(body)]
	DirAccess.make_dir_recursive_absolute(import_dir)
	var file := FileAccess.open(import_dir.path_join(id + ".gpx"), FileAccess.WRITE)
	if file == null or not file.store_string(text):
		return {"ok": false, "message": TranslationServer.translate("Could not save the route: %s") % error_string(FileAccess.get_open_error()), "id": id}
	file.close()
	var entry := _summary(id, route, false)
	entry.drawn = draft.layout()
	var index := _index().filter(func(e): return e.id != id)
	index.append(entry)
	JsonFile.write(import_dir.path_join("index.json"), index)
	return {"ok": true, "message": "", "id": id}


## A drawn route as the editor opens it: {id, name, track: [[lat, lon]...], layout}, or {} when id is not one.
static func drawn(id: String) -> Dictionary:
	var found := _index().filter(func(e): return e.id == id and e.has("drawn"))
	if found.is_empty():
		return {}
	var track := []
	var parser := XMLParser.new()
	if parser.open(import_dir.path_join(id + ".gpx")) == OK:
		while parser.read() == OK:
			if parser.get_node_type() == XMLParser.NODE_ELEMENT and parser.get_node_name() == "trkpt":
				track.append([parser.get_named_attribute_value_safe("lat").to_float(), parser.get_named_attribute_value_safe("lon").to_float()])
	return {"id": id, "name": found[0].name, "track": track, "layout": found[0].drawn}


static func delete(id: String) -> void:
	DirAccess.remove_absolute(import_dir.path_join(id + ".gpx"))
	JsonFile.write(import_dir.path_join("index.json"), _index().filter(func(e): return e.id != id))


static func _index() -> Array:
	var index = JsonFile.read(import_dir.path_join("index.json"))
	return index if index is Array else []


static func _summary(id: String, route: Route, bundled: bool) -> Dictionary:
	return {"id": id, "name": route.name, "distance": route.distance, "ascent": route.ascent,
		"has_elevation": route.has_elevation, "bundled": bundled, "start": [route.lat[0], route.lon[0]]}
