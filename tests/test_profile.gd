extends RefCounted

const DIR := "user://test/profile"


func _fresh(t) -> RiderProfile:
	t.clean(DIR)
	var profile := RiderProfile.new()
	profile.path = DIR + "/profile.json"
	profile.load_profile()
	return profile


func test_initials(t) -> void:
	t.check(UI.initials("anna berg van dijk") == "AB", "first letters of two words")
	t.check(UI.initials("Rider") == "R", "one word, one letter")
	t.check(UI.initials("  ben  ") == "B", "spaces ignored")


func test_defaults(t) -> void:
	var p := _fresh(t)
	t.check(p.data.weight_kg == 75.0 and p.data.ftp_w == 200 and not p.data.has("bike_kg"), "default values, no bike weight")
	t.check(p.data.max_hr == null and p.data.units == "metric", "max HR unset, metric")
	t.check(p.reset_message == "", "no reset message on first launch")
	p.free()


func test_out_of_range_ftp_is_refused(t) -> void:
	var p := _fresh(t)
	p.set_value("ftp_w", 250)
	var error := p.set_value("ftp_w", 900)
	t.check(error.contains("50") and error.contains("600"), "message states the range: " + error)
	t.check(p.data.ftp_w == 250, "previous FTP kept")
	p.free()


func test_clearing_max_hr(t) -> void:
	var p := _fresh(t)
	p.set_value("max_hr", 185)
	t.check(p.set_value("max_hr", null) == "", "clearing accepted")
	p.load_profile()
	t.check(p.data.max_hr == null, "saved as unset")
	p.free()


func test_values_persist(t) -> void:
	var p := _fresh(t)
	p.set_value("ftp_w", 250)
	p.set_value("weight_kg", 68.0)
	p.load_profile()
	t.check(p.data.ftp_w == 250 and p.data.weight_kg == 68.0, "restored after reload")
	p.free()


func test_corrupt_file_resets(t) -> void:
	var p := _fresh(t)
	var file := FileAccess.open(p.path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	p.load_profile()
	t.check(p.reset_message != "", "user is told")
	t.check(p.data.ftp_w == 200, "defaults restored")
	p.free()


func test_imperial_display(t) -> void:
	var p := _fresh(t)
	p.set_value("units", "imperial")
	t.check(p.format_weight(75.0) == "165.3 lb", "75 kg shows as 165.3 lb, got " + p.format_weight(75.0))
	t.check(p.data.weight_kg == 75.0, "stored value still metric")
	p.free()


func test_language_setting(t) -> void:
	var p := _fresh(t)
	t.check(p.data.language == "auto", "automatic by default")
	t.check(p.set_value("language", "de") != "", "unknown language refused")
	t.check(p.set_value("language", "fr") == "" and TranslationServer.get_locale() == "fr", "French applied")
	p.load_profile()
	t.check(p.data.language == "fr", "kept after reload")
	t.check(p.set_value("language", "en") == "" and TranslationServer.get_locale() == "en", "English applied")
	p.free()


func test_profile_without_language(t) -> void:
	var p := _fresh(t)
	JsonFile.write(p.path, {"ftp_w": 250, "units": "imperial", "bike_kg": 12.0})
	p.load_profile()
	t.check(p.data.ftp_w == 250 and p.data.units == "imperial", "other values kept, an old bike weight ignored")
	t.check(p.data.language == "auto", "language is automatic")
	p.free()


func test_ftp_nudge(t) -> void:
	var p := _fresh(t)
	p.nudge_path = DIR + "/ftp_nudge.json"
	t.check(not p.ftp_nudge_due(1) and p.ftp_nudge_due(2), "due from 2 rides with the default FTP")
	p.ftp_nudge_answered(2)
	t.check(not p.ftp_nudge_due(6) and p.ftp_nudge_due(7), "Later at 2: not at 6, again at 7")
	var reloaded := _fresh_keep(p)
	t.check(not reloaded.ftp_nudge_due(6) and reloaded.ftp_nudge_due(7), "state survives a reload")
	reloaded.free()
	p.ftp_nudge_answered(7)
	p.ftp_nudge_answered(12)
	t.check(not p.ftp_nudge_due(100), "never after 3 answers")
	t.clean(DIR)
	p.set_value("ftp_w", 250)
	t.check(not p.ftp_nudge_due(2), "never with FTP 250 W")
	p.free()


func _fresh_keep(p: RiderProfile) -> RiderProfile:
	var q := RiderProfile.new()
	q.path = p.path
	q.nudge_path = p.nudge_path
	q.load_profile()
	return q


func test_time_of_day(t) -> void:
	var p := _fresh(t)
	t.check(p.data.time_of_day == "morning", "morning by default")
	t.check(p.set_value("time_of_day", "night") == "", "night accepted")
	t.check(p.set_value("time_of_day", "noon") != "", "noon refused")
	p.load_profile()
	t.check(p.data.time_of_day == "night", "night saved")
	p.free()


const ROOT := "user://test/profiles"
const SUMMARY := {"moving_time": 60, "distance": 500.0, "avg_power": 150, "tss": 2}


## A profile whose root is a clean test folder; restores the static paths use_profile() re-points.
func _with_profiles(t, body: Callable) -> void:
	var saved := [RideHistory.dir, ClimbBests.dir, WorkoutLibrary.store_path]
	t.clean(ROOT)
	RiderProfile._remove_tree(ROOT.path_join("profiles"))
	RiderProfile._remove_tree(ROOT.path_join("rides"))
	var p := RiderProfile.new()
	p.root = ROOT
	body.call(p)
	p.free()
	RideHistory.dir = saved[0]
	ClimbBests.dir = saved[1]
	WorkoutLibrary.store_path = saved[2]
	TranslationServer.set_locale("en")  # use_profile applies the profile's automatic language


func _reloaded(p: RiderProfile) -> RiderProfile:
	var q := RiderProfile.new()
	q.root = p.root
	q.load_profiles()
	q.use_profile(q.active_id)
	return q


func test_upgrade_keeps_single_profile_data(t) -> void:
	_with_profiles(t, func(p: RiderProfile):
		JsonFile.write(ROOT + "/profile.json", {"ftp_w": 250})
		p.load_profiles()
		p.use_profile(p.active_id)
		t.check(p.profiles.size() == 1 and p.active_name() == "Rider", "one profile named Rider")
		t.check(p.data.ftp_w == 250, "existing FTP kept")
		t.check(JsonFile.read(ROOT + "/profiles.json") is Dictionary, "profiles.json written"))


func test_profile_names(t) -> void:
	_with_profiles(t, func(p: RiderProfile):
		p.load_profiles()
		t.check(p.add_profile("  Anna ") == "" and p.active_name() == "Anna", "added trimmed and active")
		t.check(p.add_profile("anna") != "", "duplicate ignoring case refused")
		t.check(p.add_profile("   ") != "" and p.add_profile("x".repeat(21)) != "", "empty and 21 chars refused")
		t.check(p.add_profile("x".repeat(20)) == "", "20 chars accepted")
		p.add_profile("Cleo")
		p.add_profile("Dan")
		t.check(p.profiles.size() == 5 and p.add_profile("Eve") != "", "a 6th profile refused")
		p.set_value("ftp_w", 280)
		t.check(p.rename_profile("Rider") != "", "rename to another profile's name refused")
		t.check(p.rename_profile("dan") == "", "rename to own name in other case accepted")
		t.check(p.active_name() == "dan" and p.data.ftp_w == 280, "renamed, data kept"))


func test_new_rider_values(t) -> void:
	_with_profiles(t, func(p: RiderProfile):
		p.load_profiles()
		t.check(p.add_profile("Ben", 2, {"ftp_w": 1000}) != "" and p.profiles.size() == 1, "a refused FTP creates nothing")
		t.check(p.add_profile("Ben", 2, {"ftp_w": 231.6, "weight_kg": 64.0}) == "", "added with values")
		t.check(p.data.ftp_w == 232 and p.data.weight_kg == 64.0 and p.data.max_hr == null, "values set, the rest default")
		t.check(p.colour_of(1) == 2 and p.colour_of(0) == 0, "chosen colour kept, older profile by its place")
		t.check(p.value_of("", "ftp_w") == 200 and p.value_of(p.active_id, "ftp_w") == 232, "FTP read without switching"))


func test_switching_profiles(t) -> void:
	_with_profiles(t, func(p: RiderProfile):
		p.load_profiles()
		p.use_profile("")
		p.set_value("ftp_w", 280)
		RideHistory.save({"id": "r1", "start": "2026-12-01T10:00:00", "samples": {"lat": []}, "summary": SUMMARY})
		var anna := p.active_id
		p.add_profile("Ben")
		t.check(p.data.ftp_w == 200 and RideHistory.list().is_empty(), "Ben starts from defaults, no rides")
		var ben := p.active_id
		p.use_profile(anna)
		t.check(p.data.ftp_w == 280 and RideHistory.list().size() == 1, "Anna's FTP and ride back")
		p.use_profile(ben)
		var q := _reloaded(p)
		t.check(q.active_id == ben and q.data.ftp_w == 200, "active profile survives a restart")
		q.free())


func test_deleting_profiles(t) -> void:
	_with_profiles(t, func(p: RiderProfile):
		p.load_profiles()
		p.use_profile(p.active_id)
		t.check(not p.delete_profile(), "last profile cannot be deleted")
		JsonFile.write(ROOT + "/devices.json", {"trainer": {"id": "a", "name": "Kickr"}})
		JsonFile.write(ROOT + "/routes/index.json", [])
		RideHistory.save({"id": "r1", "start": "2026-12-01T10:00:00", "samples": {"lat": []}, "summary": SUMMARY})
		p.add_profile("Ben")
		var ben_dir := p.profile_dir(p.active_id)
		RideHistory.save({"id": "r2", "start": "2026-12-01T11:00:00", "samples": {"lat": []}, "summary": SUMMARY})
		t.check(p.delete_profile(), "Ben deleted")
		t.check(not DirAccess.dir_exists_absolute(ben_dir), "Ben's folder removed")
		t.check(p.active_name() == "Rider" and RideHistory.list().size() == 1, "Rider active with her ride")
		p.add_profile("Cleo")
		p.use_profile("")
		t.check(p.delete_profile() and p.active_name() == "Cleo", "first profile deleted, Cleo active")
		t.check(not FileAccess.file_exists(ROOT + "/rides/r1.json"), "first profile's rides removed")
		t.check(FileAccess.file_exists(ROOT + "/devices.json") and FileAccess.file_exists(ROOT + "/routes/index.json"),
			"shared devices and routes kept"))
