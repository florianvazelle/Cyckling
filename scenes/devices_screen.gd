extends Control
## Pairs the trainer, heart rate strap and ride controller, offers the simulated trainer, and sets grade
## difficulty and virtual shifting.

const KIND_TEXT := {"trainer": "Smart trainer", "hr": "Heart rate strap", "controller": "Ride controller",
	"unknown": "Unknown device"}
## Shown when a search ends with nothing found.
const TIPS := ["Wake it: turn the pedals or put on the strap.", "Close other apps that may be connected to it.",
	"Try the Show all devices switch below."]
const KIND_ICON := {"trainer": "trainer", "hr": "heart", "controller": "controller", "unknown": "unknown"}

var _rows: VBoxContainer
var _message: Label
var _search: Button
var _details_open := false


func _ready() -> void:
	var box := UI.screen(self, "Devices")
	_search = UI.button(box.get_child(0).get_child(0), "Search", func(): Trainer.stop_search() if Trainer.scanning else Trainer.search())
	_search.icon = load("res://assets/ui/icons/search.svg")
	_rows = UI.scroll(box, 12)
	_message = UI.error_label(box)
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))
	Trainer.devices_changed.connect(_refresh)
	Trainer.devices_changed.connect(_auto_search)  # the desktop adapter check may finish after the screen opens
	Trainer.found_changed.connect(_refresh)
	Trainer.message.connect(func(text): _message.text = text)
	Trainer.searched = false
	_auto_search()
	_refresh()


## Searches once when the screen opens; the web chooser needs a click, so not there.
func _auto_search() -> void:
	if not Trainer.searched and not Trainer.scanning and Trainer.bluetooth_available() and not Trainer.backend.picks_device:
		Trainer.search()


func _refresh() -> void:
	if not get_tree().process_frame.is_connected(_keep_focus):
		get_tree().process_frame.connect(_keep_focus, CONNECT_ONE_SHOT)
	for child in _rows.get_children():
		child.queue_free()
	var bluetooth := Trainer.bluetooth_available()
	var trainer = Trainer.trainer
	var held: bool = trainer is BleDevice and trainer.is_held()
	UI.caps(_search, "Stop" if Trainer.scanning else "Search")
	_search.disabled = not bluetooth
	var none: bool = trainer == null and Trainer.heart_rate == null and Trainer.controller == null
	_search.theme_type_variation = "PrimaryButton" if none and not Trainer.scanning else ""
	if trainer is BleDevice:
		for sig in [trainer.state_changed, trainer.calibration_changed]:
			if not sig.is_connected(_refresh_later):
				sig.connect(_refresh_later)
	if trainer and trainer.state == "connected" and trainer.controllable and not held:
		var banner := PanelContainer.new()
		banner.theme_type_variation = "BannerPanel"
		_rows.add_child(banner)
		UI.status(banner, tr("Your trainer is ready: %s. ERG and simulation work.") % tr(trainer.display_name), "ok").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var listing: bool = bluetooth and not Trainer.backend.picks_device \
		and (Trainer.scanning or Trainer.searched or not Trainer.found.is_empty())
	if not bluetooth:
		var reason := ""
		if Trainer.backend is NativeBleBackend or Trainer.backend is AndroidBleBackend:
			reason = tr(Trainer.backend.unavailable_reason()) if Trainer.backend.unavailable_reason() else tr("Checking the Bluetooth adapter...")
		var note := UI.status(_rows, tr("Bluetooth isn't available here. %s On the web, open the app in Chrome or Edge. You can still ride with the simulated trainer.") % reason, "warn")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif not listing:
		UI.label(_rows, "Wake your devices by turning the pedals, then press Search and pick one.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.section(_rows, "My devices")
	var trainer_card := _device_card("trainer", "Smart trainer or power meter", trainer, bluetooth)
	if held:
		UI.status(trainer_card, tr(BleDevice.HELD_TEXT), "warn").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_device_card("hr", "Heart rate strap", Trainer.heart_rate, bluetooth)
	_device_card("controller", "Ride controller (Zwift Click, Ride, Play)", Trainer.controller, bluetooth)
	if listing:
		_nearby()
	# Trainer extras below the list, so the list stays near the top while searching.
	var extras := UI.card(_rows)
	if not trainer is SimulatedTrainer:
		UI.button(extras, "Use the simulated trainer instead", Trainer.use_simulated)
	if bluetooth:
		var show_all := CheckButton.new()
		show_all.button_pressed = Trainer.show_all_devices
		show_all.toggled.connect(Trainer.set_show_all_devices)
		UI.setting_row(extras, "Show all devices").add_child(show_all)
		UI.label(extras, "For devices that don't show up, for example on a Chromebook.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(extras, "Supported trainers", UI.go.bind(get_tree(), "supported_trainers"))
	_trainer_details(extras, trainer, held)
	var riding := UI.card(_rows)
	UI.section(riding, "Riding")
	var difficulty := UI.setting_row(riding, "")
	var value: Label = difficulty.get_parent().get_child(0)
	value.text = tr("Grade difficulty: %d %%") % roundi(Trainer.grade_difficulty * 100.0)
	_fill(UI.slider(difficulty, Trainer.grade_difficulty * 100.0, 5, func(v):
		value.text = tr("Grade difficulty: %d %%") % v
		Trainer.set_grade_difficulty(v / 100.0)))
	UI.label(riding, "How much of a road's gradient the trainer makes you feel on routes.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var shifting := CheckButton.new()
	shifting.button_pressed = Trainer.virtual_shifting
	shifting.toggled.connect(Trainer.set_virtual_shifting)
	UI.setting_row(riding, "Virtual shifting").add_child(shifting)
	UI.label(riding, "For Zwift Cog and other single-speed bikes: on routes, the app holds a virtual gear. Shift with a controller, Page Up/Down or the HUD's gear buttons.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## "Nearby devices": the search state, one row per found device, or the empty result with tips.
func _nearby() -> void:
	var card := UI.card(_rows)
	var header := UI.row(card, 8)
	UI.section(header, "Nearby devices").size_flags_horizontal = SIZE_EXPAND_FILL
	if Trainer.scanning:
		var spinner := UI.icon(header, "search", UI.C.muted, 20)
		spinner.pivot_offset = Vector2(10, 10)
		if UI.motion_ok(spinner):  # a looping hint, but still a spin: off with Reduce motion
			spinner.create_tween().set_loops().tween_property(spinner, "rotation", TAU, 1.2).from(0.0)
		UI.status(header, "Searching...")
		if Trainer.found.is_empty():
			UI.label(card, "Wake it by turning the pedals, then pick it from the list.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif Trainer.found.is_empty():
		UI.label(card, "No devices found", "SectionLabel")
		for tip in TIPS:
			UI.label(card, "· " + tr(tip), "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.button(card, "Search again", Trainer.search)
	for id in Trainer.found_ids():
		_found_row(card, id, Trainer.found[id])


## A whole-width flat button: type icon, name and type, then signal bars or "Connecting...".
func _found_row(parent: Control, id: String, entry: Dictionary) -> void:
	var row := Button.new()
	row.theme_type_variation = "ListRow"
	row.custom_minimum_size.y = 56
	row.focus_mode = Control.FOCUS_ALL  # the row is the tap target, so keyboards can reach it too
	row.disabled = entry.connecting
	row.pressed.connect(Trainer.connect_found.bind(id))
	parent.add_child(row)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	UI.icon(line, KIND_ICON[entry.kind])
	var names := VBoxContainer.new()
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.size_flags_vertical = SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(names)
	UI.label(names, entry.name).clip_text = true
	UI.label(names, KIND_TEXT[entry.kind], "MutedLabel").clip_text = true
	if entry.connecting:
		UI.status(line, "Connecting...", "warn").size_flags_vertical = SIZE_SHRINK_CENTER
	elif TrainerService.signal_bars(entry.rssi) > 0:
		UI.icon(line, "signal-%d" % TrainerService.signal_bars(entry.rssi), UI.C.muted)


## Device signals can fire from inside a refresh's own calls; rebuilding once at the end of the frame is enough.
## A rebuild frees the focused row; focus the screen again so the keyboard keeps working.
func _keep_focus() -> void:
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
		UI._focus_first(self)


func _refresh_later(_text := "") -> void:
	if is_inside_tree():
		_refresh.call_deferred()


## The "Trainer details" fold: spin-down calibration, trainer mass and max grade.
func _trainer_details(card: VBoxContainer, trainer, held: bool) -> void:
	var fold := Button.new()
	fold.text = ("− " if _details_open else "+ ") + tr("Trainer details")
	fold.theme_type_variation = "ListRow"
	fold.alignment = HORIZONTAL_ALIGNMENT_LEFT
	fold.custom_minimum_size.y = UI.MIN_TOUCH
	fold.focus_mode = Control.FOCUS_NONE
	fold.pressed.connect(func():
		_details_open = not _details_open
		_refresh())
	card.add_child(fold)
	UI._menu_focus(fold)  # keyboards can open it too
	if not _details_open:
		return
	if trainer is BleDevice and trainer.state == "connected" and trainer.controllable and not held:
		UI.button(card, "Calibrate", trainer.calibrate)
		if trainer.calibration:
			UI.status(card, trainer.calibration, "warn" if trainer.calibrating else "muted")
		UI.label(card, "Runs a spin-down so your trainer reads power right.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var mass := UI.setting_row(card, _mass_text(Trainer.trainer_mass_kg))
	var mass_text: Label = mass.get_parent().get_child(0)
	var mass_slider := UI.slider(mass, 0, 5, func(v):
		mass_text.text = _mass_text(v)
		Trainer.set_trainer_mass(v))
	mass_slider.min_value = 35  # the first step is Off
	mass_slider.max_value = 150
	mass_slider.set_value_no_signal(maxf(Trainer.trainer_mass_kg, 35))
	_fill(mass_slider)
	UI.label(card, "The rider and bike weight your trainer assumes, so climbs feel right for your real weight.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grade := UI.setting_row(card, tr("Max grade: %d %%") % Trainer.max_grade)
	var grade_text: Label = grade.get_parent().get_child(0)
	var grade_slider := UI.slider(grade, 0, 1, func(v):
		grade_text.text = tr("Max grade: %d %%") % v
		Trainer.set_max_grade(v))
	grade_slider.min_value = 5
	grade_slider.max_value = 20
	grade_slider.set_value_no_signal(Trainer.max_grade)
	_fill(grade_slider)
	UI.label(card, "Steeper roads are capped at this grade.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## A slider that takes its setting row's whole control column.
static func _fill(slider: HSlider) -> void:
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.custom_minimum_size.x = 0


func _mass_text(kg: float) -> String:
	return tr("Trainer mass: Off") if kg < 40 else tr("Trainer mass: %d kg") % kg


## A card for one device slot: name, coloured status, what it supports, and its actions. Search adds devices.
func _device_card(kind: String, title: String, device, bluetooth: bool) -> VBoxContainer:
	var card := UI.card(_rows)
	var connected: bool = device != null and device.state == "connected"
	var head := UI.row(card, 8)
	UI.icon(head, KIND_ICON[kind], UI.C.ok if connected else UI.C.muted, 20)
	UI.label(head, title, "MutedLabel").size_flags_vertical = SIZE_SHRINK_CENTER
	UI.label(card, device.display_name if device else "Not connected", "SectionLabel")
	if device:
		UI.status(card, "Connected" if connected else "Disconnected", "ok" if connected else "warn")
		UI.label(card, capability(device), "MutedLabel")
	elif bluetooth:
		UI.label(card, "Press Search to find it.", "MutedLabel")
	# Actions wrap under the name so long French labels never push the screen wider.
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 12)
	actions.add_theme_constant_override("v_separation", 8)
	card.add_child(actions)
	var last: Dictionary = Trainer.remembered.get(kind, {})
	if bluetooth and not connected and last:
		UI.button(actions, tr("Reconnect %s") % last.name, Trainer.scan.bind(kind))
	if device:
		UI.button(actions, "Disconnect", Trainer.disconnect_kind.bind(kind))
	if actions.get_child_count() == 0:
		actions.queue_free()
	return card


static func capability(device) -> String:
	if device is SimulatedTrainer:
		return "Simulated: the Up/Down keys or − + set your effort"
	return {"controllable trainer": "ERG and simulation supported", "power only": "Power only: you shift, the app reads your power",
		"heart rate": "Heart rate", "ride controller": "Shift and − + buttons"}.get(device.kind_label(), device.kind_label())
