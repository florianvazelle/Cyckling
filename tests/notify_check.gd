extends SceneTree
## Headless check of the Notify layer (notifications spec): godot --headless -s tests/notify_check.gd
## Separate from run_tests.gd because lifetimes, fades and clicks need frames and the autoload.

const SMALL := Vector2i(593, 356)  # the smallest logical window

var failures := 0
var notify: CanvasLayer


func _initialize() -> void:
	await process_frame
	TranslationServer.set_locale("en")
	notify = root.get_node("Notify")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED  # window pixels are layout pixels: clicks land where aimed
	root.size = SMALL
	await _lifetimes()
	await _clicks()
	await _placement()
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)


func _lifetimes() -> void:
	notify.say("Imported the map pack France.", "ok")
	await _frames(3)
	if not _shown() or notify.kind != "ok":
		_fail("an ok notification is shown")
	await create_timer(3.6).timeout
	if _shown():
		_fail("an ok notification is gone after about 3 s")
	notify.say("Could not save the ride.", "error")
	await create_timer(4.0).timeout
	if not _shown():
		_fail("an error notification stays")
	notify.say("KICKR reconnected.", "ok")
	await _frames(2)
	if notify.text != "KICKR reconnected." or notify.kind != "ok":
		_fail("a newer notification replaces the one shown, got %s %s" % [notify.kind, notify.text])
	notify.say("Hold to finish", "info", 1.0)
	await create_timer(0.7).timeout
	notify.say("Hold to finish", "info", 1.0)  # the same again restarts its lifetime
	await create_timer(0.7).timeout
	if not _shown():
		_fail("the same notification again restarts its lifetime")
	notify.result({"ok": false, "message": "x.gpx has no usable track or route points."})
	await _frames(2)
	if notify.kind != "error":
		_fail("a failed result is an error")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(20)
	if _shown():
		_fail("Esc dismisses an error")


func _clicks() -> void:
	var button := Button.new()
	button.text = "Under"
	button.position = Vector2(20, 20)
	button.size = Vector2(120, 40)
	root.add_child(button)
	var pressed := [false]
	button.pressed.connect(func(): pressed[0] = true)
	notify.say("Could not delete the ride.", "error")
	await _frames(20)
	_click(button.get_global_rect().get_center())
	await _frames(2)
	if not pressed[0]:
		_fail("a click outside the notification reaches the button under it")
	_click(notify._box.get_global_rect().get_center())
	await _frames(20)
	if _shown():
		_fail("a click on an error dismisses it")
	button.free()


func _placement() -> void:
	var page := VBoxContainer.new()
	root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(spacer)
	var bar := UI.footer(page, func(): pass, "Ride", func(): pass)
	await _frames(3)
	notify.say("A route needs at least two points, and this one has only one: tap the map again near a road to add the next point.", "error")
	await _frames(5)
	var box: Rect2 = notify._box.get_global_rect()
	if not Rect2(Vector2.ZERO, Vector2(SMALL)).encloses(box):
		_fail("a long error stays inside %s, got %s" % [SMALL, box])
	if box.end.y > bar.get_global_rect().position.y + 0.5:
		_fail("the notification sits above the footer, box ends at %d, footer starts at %d" % [box.end.y, bar.get_global_rect().position.y])
	if box.end.y < bar.get_global_rect().position.y - 20:
		_fail("the notification sits just above the footer, not elsewhere, box ends at %d" % box.end.y)
	if absf(box.get_center().x - SMALL.x / 2.0) > 2.0:
		_fail("the notification is centred, got x %d" % box.get_center().x)
	if box.size.y < 40:
		_fail("a long error wraps onto several lines, got %d px high" % box.size.y)
	notify.clear()
	page.free()


func _shown() -> bool:
	return notify._box.visible and notify.text != ""


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fail(text: String) -> void:
	print("FAIL ", text)
	failures += 1
