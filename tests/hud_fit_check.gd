extends SceneTree
## Headless check that the ride HUD fits small windows: godot --headless -s tests/hud_fit_check.gd
## Separate from run_tests.gd because the HUD needs the autoloads and a few frames, which tests in _init don't get.
## Builds the HUD in a SubViewport per demo ride and size, and exits non-zero on any problem.

## Logical sizes: a real 800×480 window (shown at the 1.35 small-window scale) and the base size.
const SIZES := [Vector2i(593, 356), Vector2i(1280, 720)]

var failures := 0


func _initialize() -> void:
	await process_frame
	TranslationServer.set_locale("en")  # the rider's saved language would change every width measured here
	var recorder: RideRecorder = root.get_node("Recorder")
	recorder.current_path = "user://tests/hud_fit/current.jsonl"  # never touch the rider's own ride files
	DirAccess.make_dir_recursive_absolute("user://tests/hud_fit")
	RideHistory.dir = "user://tests/hud_fit"
	for choice in ["workout", "free", "climb"]:
		for size in SIZES:
			await _check(choice, size)
	Demo.active = false
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)


func _check(choice: String, size: Vector2i) -> void:
	var trainer: TrainerService = root.get_node("Trainer")
	Demo.prepare(choice, trainer)
	Demo.active = false  # the demo would finish the ride after a few seconds
	trainer.trainer.effort = 0  # first check the waiting state, then the ride
	trainer.trainer._update()
	var viewport := SubViewport.new()
	viewport.size = size
	root.add_child(viewport)
	var hud: Control = load("res://scenes/ride_screen.tscn").instantiate()
	viewport.add_child(hud)
	for i in 10:
		await process_frame
	_measure(hud, "%s at %dx%d, waiting" % [choice, size.x, size.y], size)
	var back_gap: float = hud._back.get_global_rect().position.x - hud._controls_stack.get_global_rect().position.x
	if absf(back_gap) > 0.5:
		_fail("%s at %dx%d, waiting: Back starts %d px into the controls card" % [choice, size.x, size.y, back_gap])
	trainer.trainer.effort = 140
	trainer.trainer._update()
	for i in 10:
		await process_frame
	_measure(hud, "%s at %dx%d, riding" % [choice, size.x, size.y], size)
	hud.update_grade(-12.5, 2112.0, 1126.0)  # the widest readout: two digits, four-digit altitude and climbed
	for i in 3:
		await process_frame
	_check_grade(hud, choice, "%s at %dx%d, grade" % [choice, size.x, size.y], size)
	if not UI.is_compact(size):
		_check_large(hud, "%s at %dx%d, riding" % [choice, size.x, size.y], size)
	for i in 10:  # a heart rate strap adds a cell to the metrics bar
		trainer.trainer.values["hr"] = 152
		await process_frame
	_measure(hud, "%s at %dx%d, with heart rate" % [choice, size.x, size.y], size)
	if choice == "workout":  # ERG off: the gear card beside Skip and +1 min
		hud._erg.button_pressed = false
		await create_timer(1.2).timeout
		if not hud._ladder.visible:
			_fail("workout at %dx%d: ERG off shows the gear" % [size.x, size.y])
		_measure(hud, "workout at %dx%d, ERG off" % [size.x, size.y], size)
		hud._erg.button_pressed = true
	hud._debug_label.get_parent().visible = true  # the F3 debug view
	for i in 5:
		await process_frame
	_measure(hud, "%s at %dx%d, debug view" % [choice, size.x, size.y], size)
	hud._debug_label.get_parent().visible = false
	if not UI.is_compact(size):
		_check_large(hud, "%s at %dx%d, with heart rate" % [choice, size.x, size.y], size)
		await _check_resize(hud, viewport, "%s from %dx%d" % [choice, size.x, size.y], size)
		if choice == "workout":
			await _check_hiding(hud, "%s at %dx%d" % [choice, size.x, size.y])
	if choice == "climb":
		await _check_climb(hud, size)
	var recorder: RideRecorder = root.get_node("Recorder")
	var settings: Control = hud.open_settings()  # sound and graphics over the ride: it pauses, and fits
	for i in 10:
		await process_frame
	if recorder.state != RideRecorder.State.PAUSED:
		_fail("%s: settings pause the ride" % choice)
	for problem in LayoutCheck.problems(settings, Rect2(Vector2.ZERO, size)):
		_fail("%s at %dx%d, settings: %s" % [choice, size.x, size.y, problem])
	settings.close()
	await create_timer(0.4).timeout
	if recorder.state != RideRecorder.State.RECORDING:
		_fail("%s: closing settings resumes the ride" % choice)
	viewport.free()
	if recorder.state != RideRecorder.State.IDLE:
		recorder.finish()
	recorder.discard_current()


## Large windows: the ride controls top left, the metrics card centred with the banner in it, Camera, Settings
## and ? top right, and the trainer card bottom right.
func _check_large(hud: Control, name: String, size: Vector2i) -> void:
	var metrics: Control = hud._top.get_child(1)
	if hud._top.get_child_count() != 3 or not metrics is PanelContainer:
		_fail("%s: the top row holds the metrics card between its two sides" % name)
	var off: float = metrics.get_global_rect().get_center().x - size.x / 2.0
	if absf(off) > 2.0:
		_fail("%s: the metrics card is %.1f px off centre" % [name, off])
	if hud._controls_holder.get_parent() != hud._top.get_child(0) or hud._view_holder.get_parent() != hud._top.get_child(2):
		_fail("%s: the controls sit top left, Camera, Settings and ? top right" % name)
	if not metrics.is_ancestor_of(hud._banner_panel):
		_fail("%s: the banner sits in the metrics card" % name)
	if hud._trainer_stack.get_parent() != hud._trainer_holder or hud._trainer_holder.get_parent() != hud._bottom_row:
		_fail("%s: the trainer card sits bottom right" % name)
	var trainer: TrainerService = root.get_node("Trainer")
	var kept = trainer.trainer
	trainer.trainer = null  # read the status line without a trainer, then put it back before the next frame
	hud._update_buttons()
	if hud._trainer_name.text != tr("Not connected") and not hud._trainer_name.text.ends_with(tr("Not connected")):
		_fail("%s: with no trainer the status line says Not connected, got \"%s\"" % [name, hud._trainer_name.text])
	trainer.trainer = kept
	hud._update_buttons()


## Small and back: the layout moves both ways and fits each time.
func _check_resize(hud: Control, viewport: SubViewport, name: String, size: Vector2i) -> void:
	for step in [SIZES[0], size]:
		viewport.size = step
		for i in 5:
			await process_frame
		_measure(hud, "%s to %dx%d" % [name, step.x, step.y], step)
	_check_large(hud, "%s and back" % name, size)


## While recording the whole action card fades after 4 s idle and the lap card keeps its place; paused, it stays.
func _check_hiding(hud: Control, name: String) -> void:
	var lap: Vector2 = hud._lap_label.get_global_rect().position
	await create_timer(hud.HIDE_AFTER_S + 0.6).timeout
	if hud._controls_holder.get_child(0).visible:
		_fail("%s: the action card hides after 4 s without input" % name)
	if hud._lap_label.get_global_rect().position != lap:
		_fail("%s: the lap card moved when the controls hid" % name)
	hud._toggle_pause()
	for i in 5:
		await process_frame
	if not hud._controls_holder.get_child(0).visible:
		_fail("%s: paused, the action card shows" % name)
	hud._toggle_pause()


## On a climb the route banner shows it, in place of the route text and profile. Small windows show it as the only
## card in the middle; large ones keep the middle clear, with the banner in the metrics card.
func _check_climb(hud: Control, size: Vector2i) -> void:
	var name := "climb at %dx%d, on the climb" % [size.x, size.y]
	var climb: Dictionary = RouteLibrary.selected.climbs()[0]
	var at: float = climb.start + 100.0
	hud.show_climb(climb, at, 60)
	hud.update_route("Route progress", at)  # the world calls both every frame, in this order or the other
	for i in 10:
		await process_frame
	_measure(hud, name, size)
	if hud._banner.text == "Route progress" or not hud._climb_profile.visible or hud._route_profile.visible:
		_fail("%s: the banner shows the climb, got \"%s\"" % [name, hud._banner.text])
	var top: float = hud._top.get_global_rect().end.y
	var bottom: float = hud._bottom_row.get_global_rect().position.y
	var cards := 0
	for panel in hud._page.find_children("*", "PanelContainer", true, false):
		var rect: Rect2 = panel.get_global_rect()
		if panel.is_visible_in_tree() and rect.position.y >= top and rect.end.y <= bottom:
			cards += 1
	var want := 1 if UI.is_compact(size) else 0
	if cards != want:
		_fail("%s: %d cards in the middle, want %d" % [name, cards, want])
	hud.show_climb({}, climb.end + 10.0, 0)
	hud.update_route("Route progress", climb.end + 10.0)
	if hud._banner.text != "Route progress" or hud._climb_profile.visible or not hud._route_profile.visible:
		_fail("%s: over the top the banner shows the route again, got \"%s\"" % [name, hud._banner.text])


## The grade readout sits in the lap card on free and route rides, never in the banner, and workouts have none.
func _check_grade(hud: Control, choice: String, name: String, size: Vector2i) -> void:
	if choice == "workout":
		if hud._grade != null:
			_fail("%s: a workout shows no grade readout" % name)
		return
	if hud._grade == null or not hud._grade.is_visible_in_tree():
		_fail("%s: the lap card shows the grade readout" % name)
		return
	if hud._grade.get_parent() != hud._lap_label.get_parent() or hud._banner_panel.is_ancestor_of(hud._grade):
		_fail("%s: the readout is in the lap card, not the banner" % name)
	if not Rect2(Vector2.ZERO, size).encloses(hud._grade.get_global_rect()):
		_fail("%s: the readout lies inside the window, got %s" % [name, hud._grade.get_global_rect()])
	_measure(hud, name, size)


func _measure(hud: Control, name: String, size: Vector2i) -> void:
	for problem in LayoutCheck.problems(hud, Rect2(Vector2.ZERO, size)):
		_fail("%s: %s" % [name, problem])
	var page: Control = hud.get_child(0)
	var need := page.get_combined_minimum_size() + Vector2(32, 32)  # the page's 16 px margins
	if need.x > size.x + 0.5 or need.y > size.y + 0.5:
		_fail("%s: the HUD needs %dx%d" % [name, need.x, need.y])


func _fail(text: String) -> void:
	failures += 1
	printerr("FAIL " + text)
