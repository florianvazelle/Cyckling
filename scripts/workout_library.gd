class_name WorkoutLibrary
## Workout templates (data/workouts.json): expansion into timed blocks, metrics, filters and the rider's saved list.
## A block's numbers may be expressions over the template parameters, evaluated with Godot's Expression.

const TEMPLATES_PATH := "res://data/workouts.json"
const EFFORTS := ["easy", "moderate", "hard", "very hard"]
const SORTS := ["default", "shortest", "longest", "hardest", "most TSS"]
const TABS := ["Favourites", "My workouts", "Library"]
const RACES := ["Ironman", "70.3", "TT"]

static var store_path := "user://workouts.json"
## The workout chosen for the next ride: {name, segments}, or {} for a free ride.
static var selected := {}
static var _templates := []


static func templates() -> Array:
	if _templates.is_empty():
		var data = JsonFile.read(TEMPLATES_PATH)
		_templates = data if data is Array else []
	return _templates


static func template(id: String) -> Dictionary:
	for t in templates():
		if t.id == id:
			return t
	return {}


## Makes a template, with its default parameters, the workout of the next ride.
static func select_template(id: String) -> void:
	var t := template(id)
	selected = {"name": t.name, "template": t.id, "segments": expand(t, {})}


## Parameters limited to each one's range and step; missing ones take their default.
static func clamp_params(t: Dictionary, params: Dictionary) -> Dictionary:
	var out := {}
	for name in t.params:
		var spec: Dictionary = t.params[name]
		var value := float(params.get(name, spec.default))
		out[name] = clampf(snappedf(value, spec.get("step", 1.0)), spec.min, spec.max)
	return out


## Blocks as {duration (s), from, to (% FTP)}; steady blocks have from == to.
static func expand(t: Dictionary, params: Dictionary) -> Array:
	var out := []
	_expand_blocks(t.blocks, clamp_params(t, params), out, t.id)
	return out


static func _expand_blocks(blocks: Array, p: Dictionary, out: Array, id: String) -> void:
	for b in blocks:
		if b.has("repeat"):
			for i in int(_eval(b.repeat, p, id)):
				var inner := p.duplicate()
				if b.has("index"):
					inner[b.index] = float(i)
				_expand_blocks(b.blocks, inner, out, id)
			continue
		var duration := roundi(_eval(b.duration, p, id))
		if duration > 0 and b.get("free", false) == true:
			out.append({"duration": duration, "from": 50.0, "to": 50.0, "free": true})  # no target; 50 % like imports
		elif duration > 0:
			out.append({"duration": duration, "from": _eval(b.get("power", b.get("from")), p, id),
				"to": _eval(b.get("power", b.get("to")), p, id)})


static func _eval(value: Variant, p: Dictionary, id: String) -> float:
	if value is float or value is int:
		return value
	var expression := Expression.new()
	if expression.parse(str(value), PackedStringArray(p.keys())) != OK:
		push_error("Workout %s: cannot parse '%s': %s" % [id, value, expression.get_error_text()])
		return 0.0
	var result = expression.execute(p.values())
	if expression.has_execute_failed() or not (result is float or result is int):
		push_error("Workout %s: cannot evaluate '%s'" % [id, value])
		return 0.0
	return result


## Target in % FTP for each second of the workout (ramps sampled at mid-second).
static func targets_per_second(segments: Array) -> Array:
	var out := []
	for s in segments:
		for i in s.duration:
			out.append(s.from + (s.to - s.from) * (i + 0.5) / s.duration)
	return out


static func metrics(segments: Array) -> Dictionary:
	var pcts := targets_per_second(segments)
	var np = RideMetrics.normalized_power(pcts)
	if np == null:
		np = RideMetrics.average(pcts) if not pcts.is_empty() else 0.0
	var intensity: float = np / 100.0
	return {"duration": pcts.size(), "if": intensity, "tss": pcts.size() * intensity * intensity / 36.0, "effort": effort(intensity)}


static func effort(intensity: float) -> String:
	if intensity < 0.70:
		return "easy"
	if intensity < 0.85:
		return "moderate"
	if intensity < 0.95:
		return "hard"
	return "very hard"


## Every template (default parameters), saved variant and imported workout, with metrics and favourite flag.
## source is "library", "variant" or "import".
static func entries() -> Array:
	var store := _store()
	var list := []
	for t in templates():
		list.append(_entry(t, {}, t.id, t.name, store, "library"))
	for v in store.variants:
		var t := template(v.template)
		if not t.is_empty():
			list.append(_entry(t, v.params, v.id, v.name, store, "variant"))
	for i in store.imports:
		# JSON gives durations back as floats; blocks need whole seconds
		var blocks: Array = i.segments.map(func(s):
			var block := {"duration": int(s.duration), "from": float(s.from), "to": float(s.to)}
			if s.get("free", false) == true:
				block.free = true  # a free ride block: ridden on gears
			return block)
		var built: bool = i.get("built", false) == true  # made in the workout editor rather than read from a file
		var entry := {"id": i.id, "name": i.name, "goal": "Custom" if built else "Imported", "template": "", "params": {},
			"segments": blocks, "favorite": i.id in store.favorites, "source": "import", "race": [], "built": built,
			"layout": i.get("layout", []).map(func(g): return {"start": int(g.start), "count": int(g.count), "times": int(g.times)})}
		entry.merge(metrics(blocks))
		list.append(entry)
	return list


static func _entry(t: Dictionary, params: Dictionary, id: String, name: String, store: Dictionary, source: String) -> Dictionary:
	var entry := {"id": id, "name": name, "goal": t.goal, "template": t.id, "params": clamp_params(t, params),
		"favorite": id in store.favorites, "source": source, "race": t.get("race", [])}
	entry.merge(metrics(expand(t, params)))
	return entry


## The entry's blocks: stored ones for imports, else its template expanded with params (the entry's by default).
static func segments(entry: Dictionary, params: Variant = null) -> Array:
	if entry.source == "import":
		return entry.segments
	return expand(template(entry.template), entry.params if params == null else params)


## tab is one of TABS. My workouts holds the rider's own workouts: imports, built ones and saved variants.
static func in_tab(list: Array, tab: String) -> Array:
	match tab:
		"Favourites": return list.filter(func(e): return e.favorite)
		"My workouts": return list.filter(func(e): return e.source != "library")
	return list.filter(func(e): return e.source == "library")


## filters: search, goal, effort, race, min_minutes, max_minutes, max_tss (each optional).
static func filter(list: Array, filters: Dictionary) -> Array:
	var search: String = filters.get("search", "").to_lower()
	return list.filter(func(e):
		# matches the shown (translated) name and goal as well as the English ones
		var words := "%s %s %s %s" % [e.name, e.goal, TranslationServer.translate(e.name), TranslationServer.translate(e.goal)]
		return (search == "" or words.to_lower().contains(search)) \
			and filters.get("goal", e.goal) == e.goal \
			and filters.get("effort", e.effort) == e.effort \
			and (not filters.has("race") or filters.race in e.race) \
			and e.duration >= filters.get("min_minutes", 0) * 60 \
			and e.duration <= filters.get("max_minutes", INF) * 60 \
			and e.tss <= filters.get("max_tss", INF))


static func sort(list: Array, by: String) -> Array:
	var sorted := list.duplicate()
	match by:
		"shortest": sorted.sort_custom(func(a, b): return a.duration < b.duration)
		"longest": sorted.sort_custom(func(a, b): return a.duration > b.duration)
		"hardest": sorted.sort_custom(func(a, b): return a.if > b.if)
		"most TSS": sorted.sort_custom(func(a, b): return a.tss > b.tss)
		_: sorted.sort_custom(func(a, b): return a.favorite and not b.favorite)
	return sorted


static func set_favorite(id: String, favorite: bool) -> void:
	var store := _store()
	store.favorites.erase(id)
	if favorite:
		store.favorites.append(id)
	JsonFile.write(store_path, store)


static func save_variant(template_id: String, name: String, params: Dictionary) -> String:
	var store := _store()
	var id := "variant-%d-%d" % [Time.get_unix_time_from_system(), store.variants.size()]
	store.variants.append({"id": id, "template": template_id, "name": name, "params": clamp_params(template(template_id), params)})
	JsonFile.write(store_path, store)
	return id


## Stores the imported blocks themselves, in % FTP.
## shortcut: a long imported file grows workouts.json, fine for hundreds of blocks; move to one file per import if that hurts.
static func save_import(name: String, blocks: Array) -> String:
	var store := _store()
	var id := "import-%d-%d" % [Time.get_unix_time_from_system(), store.imports.size()]
	store.imports.append({"id": id, "name": name, "segments": blocks})
	JsonFile.write(store_path, store)
	return id


## Stores a workout built in the editor: its flat blocks, as an import, and its repeat groups for editing again.
static func save_built(name: String, segments: Array, layout: Array) -> String:
	var store := _store()
	var id := "built-%d-%d" % [Time.get_unix_time_from_system(), store.imports.size()]
	store.imports.append({"id": id, "name": name, "segments": segments, "layout": layout, "built": true})
	JsonFile.write(store_path, store)
	return id


## Replaces the rider's own workout (imported or built) in place: same id, so favourites and selection follow.
static func update_own(id: String, name: String, segments: Array, layout: Array) -> void:
	var store := _store()
	for i in store.imports:
		if i.id == id:
			i.name = name
			i.segments = segments
			i.layout = layout
	JsonFile.write(store_path, store)


static func delete_import(id: String) -> void:
	var store := _store()
	store.imports = store.imports.filter(func(i): return i.id != id)
	store.favorites.erase(id)
	JsonFile.write(store_path, store)


static func _store() -> Dictionary:
	var data = JsonFile.read(store_path)
	if not data is Dictionary:
		data = {}
	return {"favorites": data.get("favorites", []), "variants": data.get("variants", []), "imports": data.get("imports", [])}
