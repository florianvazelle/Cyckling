extends RefCounted
## French translation: every interface string has a French row, and French text comes out where expected.

const CSV := "res://assets/i18n/strings.csv"
## Literals the patterns catch that never reach the screen as words (theme variations, keys, file names, units).
const NOT_TEXT := ["MutedLabel", "SectionLabel", "title", "application/gpx+xml", "%.1f mph",
	"ride-%04d-%02d-%02d-%02d%02d.%s", "warn", "library", "variant", "gear", "effort", "intensity", "erg", "unknown", "rpm",
	"free", "steady", "ramp"]  # workout editor block kinds
## The first string literal of a call or assignment that puts text on screen, or of an explicit translation.
const PATTERNS := [
	'(?:\\btr|TranslationServer\\.translate)\\("((?:[^"\\\\]|\\\\.)*)"',
	'\\bUI\\.(?:label|button|primary_button|square_button|chip|section|status|screen|metric|confirm|_entry)\\([^"\\n)]*?"((?:[^"\\\\]|\\\\.)*)"',
	'\\b_entry\\([^"\\n)]*?"((?:[^"\\\\]|\\\\.)*)"',
	'\\b_device_card\\([^"\\n)]*?"[^"]*"[^"\\n)]*?"((?:[^"\\\\]|\\\\.)*)"',
	'(?:\\.text|placeholder_text|dialog_text|ok_button_text|display_name|PERMISSION_REASON)\\s*:?=\\s*"((?:[^"\\\\]|\\\\.)*)"',
	'(?:add_item|add_button)\\("((?:[^"\\\\]|\\\\.)*)"',
	'\\breturn "((?:[^"\\\\]|\\\\.)*)"',
]


static func french_keys() -> Dictionary:
	var keys := {}
	var file := FileAccess.open(CSV, FileAccess.READ)
	file.get_csv_line()  # header
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 2 and row[1] != "":
			keys[row[0]] = row[1]
	return keys


## Needs a translation when it has a word of 3+ letters with a lower-case letter, once format codes are removed.
static func is_words(text: String) -> bool:
	var re := RegEx.create_from_string("%[-+0-9.]*[dsfx%]")
	var words := RegEx.create_from_string("[A-Za-z]{3,}")
	for m in words.search_all(re.sub(text, " ", true)):
		if m.get_string() != m.get_string().to_upper():
			return true
	return false


## Every literal that reaches the screen, from scenes/ and scripts/, plus the word lists and workout content.
static func ui_strings() -> Array:
	var found := {}
	var regexes := PATTERNS.map(func(p): return RegEx.create_from_string(p))
	for dir in ["res://scenes", "res://scripts"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			for line in FileAccess.get_file_as_string(dir.path_join(file)).split("\n"):
				var code := line.strip_edges()
				if code.begins_with("#") or "push_error" in code or "UI.go(" in code:
					continue
				for re in regexes:
					for m in re.search_all(line):
						found[m.get_string(1).c_unescape()] = file
	var lists := [HudFormat.ZONES.map(func(z): return z[1]), HudFormat.WEEKDAYS, HudFormat.MONTHS,
		_const_strings("res://scenes/ride_report.gd", "ZONE_NAMES"), RiderProfile.LABELS.values(),
		WorkoutLibrary.EFFORTS, WorkoutLibrary.SORTS, WorkoutLibrary.TABS, WorkoutLibrary.RACES, ["Any race", "Imported"],
		_const_strings("res://scenes/workouts_screen.gd", "LENGTHS"),
		_const_strings("res://scenes/workouts_screen.gd", "MAX_TSS"),
		["Music", "Ambient", "Cues", "controllable trainer", "power only", "heart rate", "ride controller"],
		_const_strings("res://scenes/devices_screen.gd", "TIPS"),
		["Smart trainer", "Heart rate strap", "Ride controller", "Unknown device"],  # devices_screen KIND_TEXT
		TrainerList.LABELS.values(), TrainerList.load_models().map(func(m): return m.note), [BleDevice.HELD_TEXT],
		_const_strings("res://scenes/my_rider.gd", "ROWS").filter(func(s): return s != s.to_lower()),
		RiderLook.items().values().reduce(func(all, list): return all + list.map(func(i): return i.name), []),
		[BikeCatalog.list()[0].model, "Rider skeleton (human template)"]]
	for t in WorkoutLibrary.templates():
		lists.append([t.name, t.goal])
		lists.append(t.params.values().map(func(p): return p.label))
	for list in lists:
		for text in list:
			found[text] = "word list or workouts.json"
	return found.keys().filter(func(s): return is_words(s) and s not in NOT_TEXT)


## The string literals of a constant array in a screen script (screens can't be loaded without the autoloads).
static func _const_strings(path: String, name: String) -> Array:
	var block := RegEx.create_from_string("(?s)const %s := \\[(.*?)\\]\\n" % name).search(FileAccess.get_file_as_string(path))
	return RegEx.create_from_string('"([^"]*)"').search_all(block.get_string(1)).map(func(m): return m.get_string(1))


func test_every_string_has_french(t) -> void:
	var keys := french_keys()
	var missing := ui_strings().filter(func(s): return not keys.has(s))
	t.check(missing.is_empty(), "%d strings without French:\n%s" % [missing.size(), "\n".join(missing)])


func test_french_keeps_placeholders(t) -> void:
	var codes := RegEx.create_from_string("%[-+0-9.]*[dsfx%]")
	var keys := french_keys()
	for key in keys:
		var a := codes.search_all(key).map(func(m): return m.get_string())
		var b := codes.search_all(keys[key]).map(func(m): return m.get_string())
		t.check(a == b, "placeholders differ for '%s'" % key)


func test_french_output(t) -> void:
	TranslationServer.set_locale("fr")
	var segments := [{"duration": 600, "from": 100.0, "to": 100.0}, {"duration": 240, "from": 55.0, "to": 55.0}]
	var banner := HudFormat.workout_banner("Zone 2", segments, 0, 250, 0.0, 598, 250)
	t.check(banner.now == "Zone 2 · seuil · 9:58 restants · cible 250 W", "banner: " + banner.now)
	t.check(banner.next == "Suivant : 4:00 récupération à 138 W", "next: " + banner.next)
	var start: int = int(Time.get_unix_time_from_datetime_string("2025-03-03T07:05:00")) - Time.get_time_zone_from_system().bias * 60
	t.check(HudFormat.date_line(start) == "lundi 3 mars 2025, 07:05", "date: " + HudFormat.date_line(start))
	var profile := RiderProfile.new()
	var error := profile.set_value("ftp_w", 900, false)
	t.check(error == "FTP : la valeur doit être comprise entre 50 et 600 W.", "range: " + error)
	profile.free()
	TranslationServer.set_locale("en")
