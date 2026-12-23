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
	var dir := import_dir if id.begins_with("import-") else BUNDLED_DIR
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


static func delete(id: String) -> void:
	DirAccess.remove_absolute(import_dir.path_join(id + ".gpx"))
	JsonFile.write(import_dir.path_join("index.json"), _index().filter(func(e): return e.id != id))


static func _index() -> Array:
	var index = JsonFile.read(import_dir.path_join("index.json"))
	return index if index is Array else []


static func _summary(id: String, route: Route, bundled: bool) -> Dictionary:
	return {"id": id, "name": route.name, "distance": route.distance, "ascent": route.ascent,
		"has_elevation": route.has_elevation, "bundled": bundled, "start": [route.lat[0], route.lon[0]]}
