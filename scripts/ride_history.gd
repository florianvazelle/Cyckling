class_name RideHistory
## Saved rides on the device: one JSON file per ride plus an index for the history list.

static var dir := "user://rides"


## Index entries, newest first. Rebuilt from the ride files if the index is missing or broken.
static func list() -> Array:
	var index = JsonFile.read(dir.path_join("index.json"))
	return index if index is Array else _rebuild_index()


static func save(ride: Dictionary) -> Error:
	var err := JsonFile.write(_path(ride.id), ride)
	if err != OK:
		return err
	var index := list().filter(func(e): return e.id != ride.id)
	index.append(_entry(ride))
	return _write_index(index)


## Returns the ride, or null when its file can't be read.
static func load_ride(id: String) -> Variant:
	var ride = JsonFile.read(_path(id))
	return ride if ride is Dictionary and ride.has("samples") else null


static func delete(id: String) -> Error:
	if FileAccess.file_exists(_path(id)):
		var err := DirAccess.remove_absolute(_path(id))
		if err != OK:
			return err
	return _write_index(list().filter(func(e): return e.id != id))


static func _path(id: String) -> String:
	return dir.path_join(id + ".json")


## The workout or route name, or "Free ride".
static func title(ride: Dictionary) -> String:
	return ride.workout.name if ride.has("workout") else ride.get("route", "Free ride")


static func _entry(ride: Dictionary) -> Dictionary:
	var s: Dictionary = ride.summary
	return {"id": ride.id, "start": ride.start, "title": title(ride), "moving_time": s.moving_time, "distance": s.distance,
		"avg_power": s.avg_power, "tss": s.tss, "has_positions": GpxWriter.has_positions(ride)}


static func _write_index(index: Array) -> Error:
	index.sort_custom(func(a, b): return float(a.start) > float(b.start))  # float(): one odd entry must not stop the save
	return JsonFile.write(dir.path_join("index.json"), index)


static func _rebuild_index() -> Array:
	var index := []
	if not DirAccess.dir_exists_absolute(dir):
		return index
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".json") or file == "index.json":
			continue
		var id := file.get_basename()
		var ride = load_ride(id)
		if ride and ride.has("summary"):
			index.append(_entry(ride))
		else:
			index.append({"id": id, "start": int(id) if id.is_valid_int() else 0, "unreadable": true})
	_write_index(index)
	return index
