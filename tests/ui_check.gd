extends SceneTree
## Headless checks of menu behaviour that needs frames and input: godot --headless -s tests/ui_check.gd
## Separate from run_tests.gd for the same reason as hud_fit_check.gd: tests in _init get no tree or input.

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ui_check: " + what)


func _initialize() -> void:
	await process_frame
	await _esc_closes_the_modal_first()
	await _modal_keeps_the_keys()
	await _arrows_and_enter()
	await _click_keeps_no_focus_look()
	await _recovery_modal()
	await _ride_modes()
	await _home_pill()
	await _workout_editor_keys()
	await _route_editor_keys()
	await _screens_fit()
	await _rider_button()  # last: it changes scene
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)


func _press_esc() -> void:
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame


## A screen with a footer and an open modal: Esc closes only the modal, a second Esc goes back.
func _esc_closes_the_modal_first() -> void:
	var screen := Control.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	var counts := {"back": 0, "cancel": 0}
	var page := UI.screen(screen, "Check")
	UI.footer(page, func(): counts.back += 1)
	var m := UI.modal(screen, "Delete", "Delete this ride?")
	m.add_button("Cancel", "normal", Callable())
	m.on_cancel = func():
		counts.cancel += 1
		m.close()
	await process_frame
	await _press_esc()
	check(counts.cancel == 1 and counts.back == 0, "Esc runs the modal's cancel once, not Back: %s" % counts)
	await create_timer(0.4).timeout
	check(not is_instance_valid(m), "the modal is gone after closing")
	await _press_esc()
	check(counts.back == 1, "with the modal gone, Esc goes back: %s" % counts)
	screen.free()


## Arrows never leave a modal for the screen behind it, whose focused button would lift over the modal.
func _modal_keeps_the_keys() -> void:
	var screen := Control.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	var page := UI.screen(screen, "Check")
	var behind := UI.button(page, "Behind", func(): pass)
	behind.grab_focus()
	await process_frame
	var m := UI.modal(screen, "Delete", "Delete this ride?")
	m.add_button("Cancel", "normal", Callable())
	m.add_button("Delete", "danger", Callable())
	await process_frame
	for action in ["ui_up", "ui_left", "ui_down", "ui_right", "ui_up", "ui_down"]:
		await _key(action)
		var owner := screen.get_viewport().gui_get_focus_owner()
		check(owner != null and m.is_ancestor_of(owner), "%s keeps the focus in the modal, got %s" % [action, owner])
	check(behind.z_index == 0, "the button behind is not lifted over the modal")
	m.close()
	await create_timer(0.4).timeout
	check(behind.has_focus(), "closing the modal gives the focus back")
	screen.free()


func _key(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var up := event.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


## Keys alone build a workout in the editor: arrows reach "Add steady", Tab reaches every control, Enter saves.
func _workout_editor_keys() -> void:
	WorkoutLibrary.store_path = DIR + "/workouts.json"  # never the rider's own workouts
	DirAccess.make_dir_recursive_absolute(DIR)
	JsonFile.write(WorkoutLibrary.store_path, {})
	load("res://scenes/workout_editor.gd").pending = {"name": "Keys", "segments": []}  # untyped: it names autoloads
	var editor = load("res://scenes/workout_editor.tscn").instantiate()
	editor.size = Vector2(1280, 720)
	root.add_child(editor)
	for i in 3:
		await process_frame
	editor._slots["add/steady"].grab_focus()
	await process_frame
	for n in 3:  # add a block, then arrow back down to the add button
		await _key("ui_accept")
		for step in 40:
			if editor._slots["add/steady"].has_focus():
				break
			await _key("ui_down")
	check(editor._items.size() == 3, "3 blocks added with arrows and Enter: %d" % editor._items.size())
	editor._slots["0/-1/min"].value = 7
	check(editor._items[0].duration == 420, "the minutes field changes the block: %d s" % editor._items[0].duration)
	var seen := {}
	for step in 120:  # one Tab cycle visits every control
		var focus: Control = editor.get_viewport().gui_get_focus_owner()
		if focus:
			seen[focus] = true
		await _key("ui_focus_next")
	var missed: Array = editor._slots.keys().filter(func(k):
		var c: Control = editor._slots[k]
		return not seen.has(c) and not (c is SpinBox and seen.has(c.get_line_edit())))
	check(missed.is_empty(), "Tab reaches every editor control, missed %s" % [missed])
	for step in 120:
		if editor._slots.has("0/-1/group") and editor._slots["0/-1/group"].has_focus():
			break
		await _key("ui_focus_next")
	await _key("ui_accept")
	check(editor._items.size() == 2 and editor._items[0].get("times", 0) == 2, "the first two blocks repeat together")
	var save: Button = editor.find_children("Main", "Button", true, false)[0]
	for step in 120:
		if save.has_focus():
			break
		await _key("ui_focus_next")
	await _key("ui_accept")
	await create_timer(0.6).timeout
	var built: Array = WorkoutLibrary.entries().filter(func(e): return e.get("built", false))
	check(built.size() == 1 and built[0].layout == [{"start": 0, "count": 2, "times": 2}] and built[0].segments.size() == 5,
		"saved with its group: %s" % [built])
	await create_timer(1.0).timeout  # UI.go back to the workouts screen
	if is_instance_valid(editor):
		editor.free()


## On a menu screen the first button has focus, Down moves it and Enter presses it. Outside one (the ride HUD)
## buttons never take focus.
func _arrows_and_enter() -> void:
	var screen := Control.new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	var page := UI.screen(screen, "Check")
	var rows := UI.scroll(page)
	var pressed := []
	for name in ["Workouts", "Routes", "History"]:
		UI.button(rows, name, func(): pressed.append(name))
	await process_frame
	await process_frame
	var first: Button = rows.get_child(0)
	check(first.has_focus(), "the first button is focused when the screen opens")
	await _key("ui_down")
	check(rows.get_child(1).has_focus(), "Down moves focus to the next button")
	await _key("ui_accept")
	check(pressed == ["Routes"], "Enter presses the focused button: %s" % [pressed])
	screen.free()
	var hud := Control.new()
	root.add_child(hud)
	check(UI.button(hud, "Pause", func(): pass).focus_mode == Control.FOCUS_NONE, "buttons outside menu screens take no focus")
	hud.free()


## A click leaves Godot's focus on the button but hidden: the button must not stay lifted once the pointer
## leaves, and Enter must show the focus rather than press the clicked button again. Down still moves on.
## In a SubViewport, because the headless window is too small to click in.
func _click_keeps_no_focus_look() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	root.add_child(view)
	var screen := Control.new()
	screen.size = Vector2(1280, 720)
	view.add_child(screen)
	var rows := UI.scroll(UI.screen(screen, "Check"))
	var pressed := []
	for name in ["Workouts", "Routes", "History"]:
		UI.menu_button(rows, name, func(): pressed.append(name))
	for i in 20:
		await process_frame
	var last: Button = rows.get_child(2)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = last.get_global_rect().get_center()
		view.push_input(click)
		await process_frame
	var away := InputEventMouseMotion.new()
	away.position = Vector2(4, 4)
	view.push_input(away)
	await create_timer(0.4).timeout
	check(pressed == ["History"] and last.has_focus() and not last.has_focus(true), "a click focuses the button, hidden: %s" % [pressed])
	check(last.scale == Vector2.ONE and last.self_modulate == Color.WHITE, "a clicked button doesn't stay lit once the pointer leaves")
	for action in ["ui_accept", "ui_up"]:
		var key := InputEventAction.new()
		key.action = action
		key.pressed = true
		view.push_input(key)
		await process_frame
		check(pressed == ["History"], "%s after a click doesn't press the button again: %s" % [action, pressed])
	check(rows.get_child(1).has_focus(true), "Enter showed the focus, then Up moved it")
	view.gui_release_focus()
	await process_frame  # the lift runs deferred on focus loss
	view.free()


## The route editor on the test pack: the wheel zooms around the pointer, Enter takes the map, Enter adds points,
## arrows pan between them, Esc gives the arrows back.
func _route_editor_keys() -> void:
	if not ClassDB.class_exists("RoadRouter"):
		check(false, "the RoadRouter extension is loaded")
		return
	var packs := DIR + "/packs"
	DirAccess.make_dir_recursive_absolute(packs)
	for f in DirAccess.get_files_at(packs):
		DirAccess.remove_absolute(packs.path_join(f))
	RidePacks.dir = packs  # never the rider's own packs or routes
	RidePacks._changed()
	RouteLibrary.import_dir = DIR + "/routes"
	check(RidePacks.import(ProjectSettings.globalize_path("res://tests/fixtures/tiny.ridepack"), "tiny.ridepack").ok, "test pack in")
	var editor = load("res://scenes/route_editor.tscn").instantiate()  # untyped: it names autoloads
	editor.size = Vector2(1280, 720)
	root.add_child(editor)
	for i in 5:
		await process_frame
	var map: RouteDrawMap = editor._map
	check(map.draft != null and map.draft.pack.name == "Test pack", "the map opens on the road pack")
	var before := map.scale_px
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = map.size / 2.0 + Vector2(100, 0)
	var under := map.to_lat_lon(wheel.position)
	map._gui_input(wheel)  # headless windows are tiny: a pushed event would land outside them
	var still := map.to_lat_lon(wheel.position)
	# Vector2 is 32-bit: near 6.6° a degree keeps about 7 digits, so 1e-5° (about 1 m, far under a pixel) is still
	check(map.scale_px > before and under.distance_to(still) < 1e-5, "the wheel zooms around the pointer: %.1f -> %.1f, off by %.8f°"
		% [before, map.scale_px, under.distance_to(still)])
	map.fit([45.45, 6.25, 45.55, 6.75])
	await create_timer(RouteDrawMap.SETTLE + 0.2).timeout  # the view settles: zoomed in, the tile loads
	await process_frame
	check(map.fine and editor._draft.router.loaded_tiles() == PackedStringArray(["N45E006"]), "zoomed in, every road")
	map.grab_focus()
	await _key("ui_accept")  # takes the map
	map.centre = Vector2(45.5, 6.3)
	await _key("ui_accept")
	check(editor._draft.points.size() == 1, "Enter adds a point at the crosshair")
	for i in 3:
		await _key("ui_right")
	check(map.centre.y > 6.5, "Right looks east: %s" % map.centre)
	await _key("ui_accept")
	check(editor._draft.legs.size() == 1 and editor._distance.value.text != "0.00 km", "a second point and its leg: %s, %s, centre %s" % [editor._distance.value.text, root.get_node("Notify").text, map.centre])
	await _key("ui_cancel")
	check(not map._crosshair and map.has_focus(), "Esc gives the arrows back, the map keeps the focus")
	await _key("ui_down")
	check(not map.has_focus(), "then Down leaves the map")
	editor.free()
	RidePacks.dir = "user://test/no-packs"
	RidePacks._changed()


const DIR := "user://tests/ui_check"


## The screens whose message labels moved to Notify still fit the smallest window, with no result label left.
func _screens_fit() -> void:
	var size := Vector2i(593, 356)
	for scene in ["devices_screen", "routes_screen", "workouts_screen", "history_screen"]:
		var viewport := SubViewport.new()
		viewport.size = size
		root.add_child(viewport)
		var screen: Control = load("res://scenes/%s.tscn" % scene).instantiate()
		viewport.add_child(screen)
		for i in 10:
			await process_frame
		for problem in LayoutCheck.problems(screen, Rect2(Vector2.ZERO, size)):
			check(false, "%s at 593x356: %s" % [scene, problem])
		check(screen.find_children("*", "Label", true, false).filter(func(l): return l.theme_type_variation == "ErrorLabel").is_empty(),
			"%s keeps no red result label" % scene)
		viewport.free()


func _write_unfinished(recorder: RideRecorder) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var lines := [JSON.stringify({"start": 1764000000, "ftp": 200})]
	for t in 180:
		lines.append(JSON.stringify({"t": t, "power": 150, "cadence": 90, "speed": 30.0, "distance": t * 8.3}))
	var file := FileAccess.open(recorder.current_path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()


## Home's rider tile shows the rider's initials and opens "Who's riding?".
func _rider_button() -> void:
	var menu := await _open_menu()
	var profile := root.get_node("Profile")
	var avatar: Button = menu.find_children("*", "Button", true, false).filter(
			func(b): return b.theme_type_variation == "Avatar").front()
	check(avatar != null and avatar.text == UI.initials(profile.active_name()), "the tile shows the initials")
	check(avatar.tooltip_text == profile.active_name(), "hovering it shows the full name")
	check(is_equal_approx(avatar.size.x, avatar.size.y), "it is square: %s" % avatar.size)
	var holder := Control.new()
	menu.add_child(holder)
	var small := UI.rider_tile(holder, "F", UI.RIDER_COLOURS[0], "", "", func(): pass, 52)
	check(small.get_combined_minimum_size() == Vector2(52, 52), "Profile's tile is square: %s" % small.get_combined_minimum_size())
	avatar.pressed.emit()
	await create_timer(1.0).timeout
	check(current_scene != null and current_scene.name == "ProfilePicker", "pressing it opens Who's riding?")
	menu.free()


func _open_menu() -> Control:
	load("res://scenes/main_menu.gd").set("_asked", true)  # skip "who's riding?"
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	for i in 3:
		await process_frame
	return menu


func _modal_in(menu: Node) -> Control:
	for node in menu.get_children():
		if node is UI.Modal and not node.has_meta("closing"):
			return node
	return null


func _press(modal: Control, text: String) -> void:
	for b in modal.buttons.get_children():
		if b is Button and b.text == TranslationServer.translate(text).to_upper():
			b.pressed.emit()
	await create_timer(0.4).timeout


## The unfinished ride modal: Esc keeps the file for next launch, Save stores it, Discard drops it.
func _recovery_modal() -> void:
	var recorder: RideRecorder = root.get_node("Recorder")
	var saved_path := recorder.current_path
	var saved_dir := RideHistory.dir
	recorder.current_path = DIR + "/current.jsonl"  # never touch the rider's own ride files
	RideHistory.dir = DIR
	_write_unfinished(recorder)
	var menu := await _open_menu()
	var m := _modal_in(menu)
	check(m != null, "an unfinished ride opens the recovery modal")
	await _press_esc()
	await create_timer(0.4).timeout
	check(_modal_in(menu) == null and FileAccess.file_exists(recorder.current_path), "Esc closes it and keeps the ride file")
	menu.free()
	menu = await _open_menu()
	check(_modal_in(menu) != null, "the ride is offered again on the next launch")
	var before := RideHistory.list().size()
	await _press(_modal_in(menu), "Save")
	check(not FileAccess.file_exists(recorder.current_path) and RideHistory.list().size() == before + 1, "Save stores the ride")
	menu.free()
	_write_unfinished(recorder)
	menu = await _open_menu()
	await _press(_modal_in(menu), "Discard")
	check(not FileAccess.file_exists(recorder.current_path) and RideHistory.list().size() == before + 1, "Discard drops it unsaved")
	menu.free()
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + file)
	recorder.current_path = saved_path
	RideHistory.dir = saved_dir


func _ride_hud(choice: String) -> Control:
	var trainer: TrainerService = root.get_node("Trainer")
	Demo.prepare(choice, trainer)
	Demo.active = false  # never start the demo's own recording
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	root.add_child(view)
	var hud: Control = load("res://scenes/ride_screen.tscn").instantiate()
	view.add_child(hud)
	for i in 10:
		await process_frame
	return hud


## Free rides have no ERG switch; a workout has one, on, and turning it off brings the gear. F3 opens the debug view.
func _ride_modes() -> void:
	TranslationServer.set_locale("en")  # the rider's saved language would change the texts checked
	var recorder: RideRecorder = root.get_node("Recorder")
	var saved_path := recorder.current_path
	recorder.current_path = DIR + "/current.jsonl"
	var hud := await _ride_hud("free")
	check(hud._erg == null, "a free ride has no ERG switch")
	var debug: Control = hud._debug_label.get_parent()
	check(not debug.visible, "the debug view starts hidden")
	var f3 := InputEventKey.new()
	f3.keycode = KEY_F3
	f3.pressed = true
	hud.get_viewport().push_input(f3)
	await process_frame
	await process_frame
	check(debug.visible and hud._debug_label.text.begins_with("Virtual shifting on"), "F3 shows the debug view: %s" % hud._debug_label.text)
	hud.get_viewport().push_input(f3.duplicate())
	await process_frame
	check(not debug.visible, "F3 again hides it")
	hud.get_parent().free()
	hud = await _ride_hud("workout")
	check(hud._erg != null and hud._erg.button_pressed, "a workout has an ERG switch, on")
	hud._erg.button_pressed = false
	await create_timer(1.2).timeout
	check(hud._pair_caption.text == "Gear" and hud._pair_value.text == "12", "ERG off shows Gear 12/24: %s %s" % [hud._pair_caption.text, hud._pair_value.text])
	hud.get_parent().free()
	if recorder.state != RideRecorder.State.IDLE:
		recorder.finish()
	recorder.discard_current()
	recorder.current_path = saved_path


## Home's device pill says when virtual shifting is on, and nothing without a controllable trainer.
func _home_pill() -> void:
	var trainer: TrainerService = root.get_node("Trainer")
	trainer.use_simulated()
	var menu := await _open_menu()
	check(menu._pill_gear != null and menu._pill_gear.is_visible_in_tree(), "the pill shows the virtual shifting cassette")
	menu.free()
	trainer.disconnect_kind("trainer")
	menu = await _open_menu()
	check(menu._pill_gear == null, "no trainer, no cassette")
	menu.free()

