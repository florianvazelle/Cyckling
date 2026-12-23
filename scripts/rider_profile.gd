class_name RiderProfile
extends Node
## The active rider profile and the list of local profiles. Values are always stored metric; units only change display.
## Listed after the other autoloads so _ready can point them at the active profile's files.

signal changed

const DEFAULTS := {"weight_kg": 75.0, "ftp_w": 200, "max_hr": null, "units": "metric", "language": "auto",
	"time_of_day": "morning", "reduce_motion": false}
const RANGES := {"weight_kg": [30.0, 200.0], "ftp_w": [50, 600], "max_hr": [100, 230]}
const LABELS := {"weight_kg": "Rider weight", "ftp_w": "FTP", "max_hr": "Max heart rate"}
const TIMES_OF_DAY := ["morning", "golden", "night"]
## Language codes with the name shown in the picker, each in its own language.
const LANGUAGES := {"auto": "Automatic", "en": "English", "fr": "Français", "de": "Deutsch", "es": "Español",
	"it": "Italiano", "pt": "Português", "nl": "Nederlands"}
const LB_PER_KG := 2.20462
const M_PER_MI := 1609.344
const MAX_PROFILES := 5
const NAME_MAX := 20
## What one profile owns in its folder. use_profile() must re-point the owner of each entry.
const PROFILE_FILES := ["profile.json", "ftp_nudge.json", "climbs.json", "workouts.json", "audio.json", "settings.json",
	"look.json", "rides"]

## Holds profiles.json and the first profile's files; later profiles live in profiles/<id>/.
var root := "user://"
var profiles: Array = []  # [{id, name}]
var active_id := ""
## False until the first-run tour's rider is picked. Kept in profiles.json; a file from before the tour reads true.
var toured := true
var path := "user://profile.json"
var nudge_path := "user://ftp_nudge.json"  # {answers, next_at} of the default-FTP nudge on Home
var data := DEFAULTS.duplicate()
## Non-empty when the stored profile could not be read and defaults were restored.
var reset_message := ""


func _ready() -> void:
	load_profiles()
	use_profile(active_id)
	if OS.has_feature("web"):
		# Ask the browser not to evict IndexedDB, which holds the profile and the rides.
		JavaScriptBridge.eval("navigator.storage && navigator.storage.persist && navigator.storage.persist()")


## Reads profiles.json; when missing or broken, the files already in root become the profile "Rider".
func load_profiles() -> void:
	var stored = JsonFile.read(root.path_join("profiles.json"))
	if stored is Dictionary and stored.get("profiles") is Array and not stored.profiles.is_empty():
		profiles = stored.profiles
		var ids := profiles.map(func(p): return p.id)
		active_id = stored.active if stored.get("active") in ids else profiles[0].id
		toured = stored.get("toured") != false
	else:
		profiles = [{"id": "", "name": "Rider"}]
		active_id = ""
		toured = false
		_save_profiles()


func profile_dir(id: String) -> String:
	return root if id == "" else root.path_join("profiles").path_join(id)


func active_name() -> String:
	return profiles.filter(func(p): return p.id == active_id)[0].name


## Points every per-profile file at the profile's folder and reloads what is kept in memory.
func use_profile(id: String) -> void:
	active_id = id
	var dir := profile_dir(id)
	path = dir.path_join("profile.json")
	nudge_path = dir.path_join("ftp_nudge.json")
	RideHistory.dir = dir.path_join("rides")
	ClimbBests.dir = dir
	RiderLook.path = dir.path_join("look.json")
	WorkoutLibrary.store_path = dir.path_join("workouts.json")
	WorkoutLibrary.selected = {}
	var recorder := get_node_or_null("/root/Recorder") if is_inside_tree() else null
	if recorder:
		recorder.current_path = dir.path_join("rides/current.jsonl")
	var audio := get_node_or_null("/root/Audio") if is_inside_tree() else null
	if audio:
		audio.settings_path = dir.path_join("audio.json")
		audio.load_settings()
	var trainer := get_node_or_null("/root/Trainer") if is_inside_tree() else null
	if trainer:
		trainer.settings_path = dir.path_join("settings.json")
		trainer.load_settings()
	load_profile()
	apply_language()
	_save_profiles()
	changed.emit()


## Adds a profile and makes it active: colour is an index into UI.RIDER_COLOURS, values optional rider values
## (metric) such as {"ftp_w": 230}; the rest keep their defaults. Returns an error message, or "" when added.
## Nothing is created when the name or a value is refused.
func add_profile(profile_name: String, colour := 0, values := {}) -> String:
	if profiles.size() >= MAX_PROFILES:
		return tr("You can have at most %d profiles.") % MAX_PROFILES
	var error := _name_error(profile_name, "")
	if error:
		return error
	for key in values:
		if _out_of_range(key, values[key]):
			return range_message(key)
	var id := "p%d" % Time.get_unix_time_from_system()
	while profiles.any(func(p): return p.id == id):
		id += "x"
	profiles.append({"id": id, "name": profile_name.strip_edges(), "colour": colour})
	use_profile(id)
	for key in values:
		set_value(key, values[key])
	return ""


## A profile's colour index: the one chosen for it, else one by its place in the list (profiles from before colours).
func colour_of(index: int) -> int:
	return int(profiles[index].get("colour", index))


## A stored value of any profile, for showing it without switching to that profile.
func value_of(id: String, key: String) -> Variant:
	var stored = JsonFile.read(profile_dir(id).path_join("profile.json"))
	var value = stored.get(key) if stored is Dictionary else null
	return DEFAULTS[key] if value == null or _out_of_range(key, value) else value


## Renames the active profile. Returns an error message, or "" when renamed.
func rename_profile(profile_name: String) -> String:
	var error := _name_error(profile_name, active_id)
	if error:
		return error
	for p in profiles:
		if p.id == active_id:
			p.name = profile_name.strip_edges()
	_save_profiles()
	changed.emit()
	return ""


## Deletes the active profile and all its data, then activates the first one left. False for the last profile.
func delete_profile() -> bool:
	if profiles.size() < 2:
		return false
	var dir := profile_dir(active_id)
	for file in PROFILE_FILES:
		_remove_tree(dir.path_join(file))
	if active_id != "":
		_remove_tree(dir)
	profiles = profiles.filter(func(p): return p.id != active_id)
	use_profile(profiles[0].id)
	return true


func _name_error(profile_name: String, own_id: String) -> String:
	var trimmed := profile_name.strip_edges()
	if trimmed.length() < 1 or trimmed.length() > NAME_MAX:
		return tr("A name must be 1 to %d characters.") % NAME_MAX
	if profiles.any(func(p): return p.id != own_id and p.name.to_lower() == trimmed.to_lower()):
		return tr("%s is already used by another profile.") % trimmed
	return ""


func finish_tour() -> void:
	toured = true
	_save_profiles()


func _save_profiles() -> void:
	var err := JsonFile.write(root.path_join("profiles.json"), {"active": active_id, "profiles": profiles, "toured": toured})
	if err != OK:
		push_error("Cannot save profiles: %s" % error_string(err))


## Removes a file, or a folder with everything in it.
static func _remove_tree(target: String) -> void:
	if DirAccess.dir_exists_absolute(target):
		for file in DirAccess.get_files_at(target):
			DirAccess.remove_absolute(target.path_join(file))
		for sub in DirAccess.get_directories_at(target):
			_remove_tree(target.path_join(sub))
	if DirAccess.dir_exists_absolute(target) or FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)


func load_profile() -> void:
	data = DEFAULTS.duplicate()
	reset_message = ""
	if not FileAccess.file_exists(path):
		return
	var stored = JsonFile.read(path)
	if not stored is Dictionary:
		reset_message = tr("Your profile could not be read, so it was reset to the defaults.")
		save()
		return
	for key in DEFAULTS:
		if stored.has(key):
			set_value(key, stored[key], false)  # an invalid stored value keeps the default


## Validates and sets one field (metric). Returns an error message, or "" when accepted.
func set_value(key: String, value: Variant, persist := true) -> String:
	if key == "units":
		if value not in ["metric", "imperial"]:
			return tr("Units must be metric or imperial.")
	elif key == "language":
		if value not in LANGUAGES:
			return tr("Language must be one of the listed languages.")
	elif key == "time_of_day":
		if value not in TIMES_OF_DAY:
			return tr("Time of day must be morning, golden hour or night.")
	elif key == "reduce_motion":
		if not value is bool:
			return tr("Reduce motion must be on or off.")
	elif not (key == "max_hr" and value == null):
		if _out_of_range(key, value):
			return range_message(key)
		value = roundi(value) if key in ["ftp_w", "max_hr"] else float(value)
	data[key] = value
	if persist:
		save()
		if key == "language":
			apply_language()
		changed.emit()
	return ""


## True when Home should suggest a ramp test: default FTP, fewer than 3 answers, enough rides saved.
func ftp_nudge_due(saved_rides: int) -> bool:
	var n := _nudge()
	return data.ftp_w == DEFAULTS.ftp_w and n.answers < 3 and saved_rides >= n.next_at


## Ramp test or Later: ask again 5 saved rides from now.
func ftp_nudge_answered(saved_rides: int) -> void:
	var n := _nudge()
	var err := JsonFile.write(nudge_path, {"answers": n.answers + 1, "next_at": saved_rides + 5})
	if err != OK:
		push_error("Cannot save FTP nudge: %s" % error_string(err))


func _nudge() -> Dictionary:
	var stored = JsonFile.read(nudge_path)
	if stored is Dictionary and stored.get("answers") is float and stored.get("next_at") is float:
		return stored
	return {"answers": 0, "next_at": 2}


func save() -> void:
	var err := JsonFile.write(path, data)
	if err != OK:
		push_error("Cannot save profile: %s" % error_string(err))


## The chosen language, or when automatic the device or browser language if there is a translation; English otherwise.
func apply_language() -> void:
	var language: String = data.language
	if language == "auto":
		language = OS.get_locale_language() if OS.get_locale_language() in LANGUAGES else "en"
	TranslationServer.set_locale(language)


## True when value is not a number inside RANGES[key].
static func _out_of_range(key: String, value: Variant) -> bool:
	return not (value is int or value is float) or value < RANGES[key][0] or value > RANGES[key][1]


func range_message(key: String) -> String:
	var low = RANGES[key][0]
	var high = RANGES[key][1]
	var unit := {"ftp_w": "W", "max_hr": "bpm"}.get(key, weight_unit()) as String
	if key == "weight_kg":
		return tr("%s must be between %.1f and %.1f %s.") % [tr(LABELS[key]), weight_to_display(low), weight_to_display(high), unit]
	return tr("%s must be between %d and %d %s.") % [tr(LABELS[key]), low, high, unit]


func imperial() -> bool:
	return data.units == "imperial"


func weight_unit() -> String:
	return "lb" if imperial() else "kg"


func weight_to_display(kg: float) -> float:
	return kg * LB_PER_KG if imperial() else kg


func weight_from_display(value: float) -> float:
	return value / LB_PER_KG if imperial() else value


func format_weight(kg: float) -> String:
	return "%.1f %s" % [weight_to_display(kg), weight_unit()]


func format_distance(meters: float) -> String:
	return "%.2f mi" % (meters / M_PER_MI) if imperial() else "%.2f km" % (meters / 1000.0)


func format_speed(mps: float) -> String:
	return "%.1f mph" % (mps * 3600.0 / M_PER_MI) if imperial() else "%.1f km/h" % (mps * 3.6)


static func format_duration(seconds: int) -> String:
	return "%d:%02d:%02d" % [seconds / 3600, seconds / 60 % 60, seconds % 60]
