class_name ClimbBests
## Personal best times per climb, kept on the device in climbs.json as {key: seconds}; sprints use sprints.json.

static var dir := "user://"


## "<route name>@<start in whole 100 m>".
static func key(route_name: String, start_m: float) -> String:
	return "%s@%d" % [route_name, int(start_m / 100.0)]


## The best time in seconds, or -1.
static func best(climb: String, file := "climbs.json") -> int:
	return int(_all(file).get(climb, -1))


## Stores the time if it beats the best; returns {best, new_best}.
static func record(climb: String, seconds: int, file := "climbs.json") -> Dictionary:
	var all := _all(file)
	var old := int(all.get(climb, -1))
	if old >= 0 and old <= seconds:
		return {"best": old, "new_best": false}
	all[climb] = seconds
	var err := JsonFile.write(dir.path_join(file), all)
	if err != OK:
		push_error("Cannot save best: %s" % error_string(err))
	return {"best": seconds, "new_best": true}


static func _all(file: String) -> Dictionary:
	var stored = JsonFile.read(dir.path_join(file))
	return stored if stored is Dictionary else {}
