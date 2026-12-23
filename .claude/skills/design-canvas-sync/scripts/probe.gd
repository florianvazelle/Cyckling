extends Control
## Builds one app state for a screenshot, picked by the PROBE environment variable. Never saves rider data:
## a ride records into user://tests/probe, and modals here only mirror the real ones' text and buttons.

var _what := OS.get_environment("PROBE")


func _ready() -> void:
	Profile.data.time_of_day = "morning"  # in memory only
	match _what:
		"world_bg", "ride_before", "ride_climb", "ride_flat", "ride_workout", "ride_workout_free", "ride_paused", "ride_settings", "ride_keys":
			_ride()
		"report", "report_discard":
			RideReport.pending = {"ride": _synthetic_ride(), "mode": "after_ride", "note": ""}
			var report: Control = load("res://scenes/ride_report.tscn").instantiate()
			add_child(report)
			if _what == "report_discard":
				await _frames(10)
				UI.confirm(report, "Discard this ride? It will not be saved.", "Discard", Callable())
		"profile_sound", "profile_graphics", "profile_delete":
			var screen: Control = load("res://scenes/profile_screen.tscn").instantiate()
			add_child(screen)
			await _frames(5)
			if _what == "profile_delete":
				UI.confirm(screen, tr("Delete %s? Their rides and settings are deleted too.") % Profile.active_name(), "Delete", Callable())
			else:
				for tab in screen.find_children("*", "Button", true, false):
					if tab.theme_type_variation == "BandTab" and tab.get_meta("value") == _what.trim_prefix("profile_"):
						tab.pressed.emit()
		"devices_riding":
			var screen: Control = load("res://scenes/devices_screen.tscn").instantiate()
			add_child(screen)
			await _frames(5)
			for tab in screen.find_children("*", "Button", true, false):
				if tab.theme_type_variation == "BandTab" and tab.get_meta("value") == "riding":
					tab.pressed.emit()
		"devices_picker":
			var screen: Control = load("res://scenes/devices_screen.tscn").instantiate()
			add_child(screen)
			await _frames(5)
			screen._open_picker("trainer")
		"history_delete":
			var screen: Control = load("res://scenes/history_screen.tscn").instantiate()
			add_child(screen)
			await _frames(5)
			UI.confirm(screen, "Delete this ride?", "Delete", Callable())
		"main", "main_demo", "main_recovery":
			load("res://scenes/main_menu.gd")._asked = true  # Home already asked who's riding
			var screen: Control = load("res://scenes/main_menu.tscn").instantiate()
			add_child(screen)
			await _frames(5)
			if _what == "main_demo":
				screen._demo_card()
			if _what != "main_recovery":
				return
			var m := UI.modal(screen, "Unfinished ride", tr("An unfinished ride of about %d min was found.") % 42)
			m.add_button("Discard", "danger", Callable())
			m.add_button("Save", "normal", Callable())
			m.add_button("Continue", "primary", Callable())


func _ride() -> void:
	Recorder.current_path = "user://tests/probe/current.jsonl"
	ClimbBests.dir = "user://tests/probe"
	DirAccess.make_dir_recursive_absolute(ClimbBests.dir)
	var workout := _what.begins_with("ride_workout")  # a workout alone, without a route
	RouteLibrary.selected = null if workout else RouteLibrary.load_route("chianti")
	RouteLibrary.selected_id = "" if workout else "chianti"
	if _what == "ride_workout":
		WorkoutLibrary.select_template("sweet-spot-3x12")
	if _what == "ride_workout_free":  # inside a free ride block: skip the warm-up once the ride records
		WorkoutLibrary.select_template("free-ride-sweet-spot")
	Trainer.use_simulated()
	if OS.get_environment("REAL_TRAINER") == "1":  # a connected smart trainer instead: no Your effort row
		Trainer._drop(Trainer.trainer)
		Trainer.trainer = load(get_script().resource_path.get_base_dir() + "/fake_trainer.gd").new()
		Trainer.add_child(Trainer.trainer)
		Trainer._apply_mode(true)
		Trainer.devices_changed.emit()
	var world: Node = load("res://scenes/free_ride.tscn").instantiate()
	add_child(world)
	await world.loaded
	world.distance = 26000.0 if _what == "ride_flat" else 3000.0
	var hud: Control = world.find_children("*", "Control", true, false).filter(func(c): return c.has_method("open_settings"))[0]
	if _what == "ride_settings":
		hud.open_settings()
		return
	if _what == "ride_keys":
		hud._toggle_keys()
		return
	if _what == "ride_before":
		return
	Trainer.trainer.effort = 90  # cadence in rpm; the gear (or ERG) sets the power
	Trainer.trainer._update()
	if _what == "world_bg":  # the world alone, the rider pedalling: the menus' background picture
		for layer in world.find_children("*", "CanvasLayer", false, false):
			layer.visible = false
	if _what == "ride_workout_free":
		await _frames(120)
		hud._player.skip()
	if _what == "ride_paused":
		await _frames(240)
		Recorder.pause()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## 45 min on Chianti: a warm-up, three efforts near threshold with rests, a cool-down, a lap each 15 min.
func _synthetic_ride() -> Dictionary:
	var ride := RideRecorder.new_ride(1796400000, 200)
	ride.route = "Chianti"
	for t in 2700:
		var block := t / 300
		var watts := 120 + t / 10 if t < 600 else (205 if block % 2 == 0 else 130) if t < 2400 else 110
		RideRecorder.append_sample(ride, {"t": t, "power": watts + (t * 7) % 11, "cadence": 88, "hr": 110 + watts / 4,
			"speed": 7.0 + watts / 60.0})
	ride.laps = [0, 900, 1800]
	RideMetrics.finalize(ride)
	return ride
