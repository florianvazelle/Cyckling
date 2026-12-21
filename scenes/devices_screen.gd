extends Control
## Pairs the trainer, heart rate strap and ride controller, offers the simulated trainer, and sets grade
## difficulty and virtual shifting. My devices has a tile per slot; a tile's Search lists only the devices that
## fit that slot, in a picker over the screen.

const KIND_TEXT := {"trainer": "Smart trainer", "hr": "Heart rate strap", "controller": "Ride controller",
	"unknown": "Unknown device"}
## Shown when a search ends with nothing found.
const TIPS := ["Wake it: turn the pedals or put on the strap.", "Close other apps that may be connected to it.",
	"Try the Show all devices switch below."]
const KIND_ICON := {"trainer": "trainer", "hr": "heart", "controller": "controller", "unknown": "unknown"}
const SLOTS := [["trainer", "Trainer / power"], ["hr", "Heart rate"], ["controller", "Controller"]]
const PICK_TITLE := {"trainer": "Pick a trainer", "hr": "Pick a heart rate strap", "controller": "Pick a controller"}

var _rows: VBoxContainer
var _message: Label
var _details_open := false
var _tab := "devices"  # the band tab shown: "devices" or "riding"
var _picker: UI.Modal  # the open device picker, or null
var _picker_kind := ""
var _picker_list: VBoxContainer


func _ready() -> void:
	var box := UI.screen(self, "Devices")
	var band: HBoxContainer = box.get_child(0).get_child(0)
	var heading: Label = band.get_child(0)
	heading.size_flags_horizontal = SIZE_FILL  # the tabs follow the title
	heading.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	heading.clip_text = false
	UI.band_tabs(band, [["devices", "My devices"], ["riding", "Riding"]], _tab, func(t):
		_tab = t
		_refresh())
	_rows = UI.scroll(box, 12)
	_message = UI.error_label(box)
	var leave := UI.go.bind(get_tree(), "main_menu")
	var back := leave
	if FirstRunTour.step == "devices":  # the tour's second step: Next goes on, Back (Esc) returns to who's riding
		leave = FirstRunTour.go_next.bind(get_tree())
		back = func():
			FirstRunTour.step = "account"
			UI.go(get_tree(), "profile_picker")
		var step := UI.label(box, "", "MutedLabel")
		step.text = FirstRunTour.progress("devices")
		step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.move_child(step, 1)
	UI.footer(box, back, "Next" if FirstRunTour.step else "Done", leave)  # every setting is saved as it changes, so Done only leaves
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


## Rebuilds the screen: a Bluetooth note across the top, then the chosen tab, My devices or Riding.
func _refresh() -> void:
	if not get_tree().process_frame.is_connected(_keep_focus):
		get_tree().process_frame.connect(_keep_focus, CONNECT_ONE_SHOT)
	for child in _rows.get_children():
		child.queue_free()
	var bluetooth := Trainer.bluetooth_available()
	var trainer = Trainer.trainer
	var held: bool = trainer is BleDevice and trainer.is_held()
	if trainer is BleDevice:
		for sig in [trainer.state_changed, trainer.calibration_changed]:
			if not sig.is_connected(_refresh_later):
				sig.connect(_refresh_later)
	if not bluetooth:
		var reason := ""
		if Trainer.backend is NativeBleBackend or Trainer.backend is AndroidBleBackend:
			reason = tr(Trainer.backend.unavailable_reason()) if Trainer.backend.unavailable_reason() else tr("Checking the Bluetooth adapter...")
		var note := UI.status(_rows, tr("Bluetooth isn't available here. %s On the web, open the app in Chrome or Edge. You can still ride with the simulated trainer.") % reason, "warn")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var center := CenterContainer.new()  # one tab's settings in a centred column, no card: the tab names them
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size.x = minf(720.0, get_viewport().get_visible_rect().size.x - 64.0)
	center.add_child(column)
	if _tab == "devices":
		_my_devices(column, bluetooth, trainer, held)
	else:
		_riding(column, trainer, held)
	_fill_picker()


## "My devices": the Scan switch and its state, a tile per slot, then the simulated trainer.
func _my_devices(card: VBoxContainer, bluetooth: bool, trainer, held: bool) -> void:
	var header := UI.row(card, 8)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	header.add_child(titles)
	if Trainer.scanning:
		UI.status(titles, "Scanning for Bluetooth devices...", "ok").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif bluetooth:
		UI.label(titles, "Wake your devices by turning the pedals, then turn on Scan.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scan := CheckButton.new()
	scan.text = "Scan"
	UI.set_icon(scan, "bluetooth")
	scan.button_pressed = Trainer.scanning
	scan.disabled = not bluetooth
	scan.size_flags_vertical = SIZE_SHRINK_CENTER
	scan.toggled.connect(func(on): Trainer.search() if on else Trainer.stop_search())  # the web opens its chooser
	header.add_child(scan)
	UI._menu_focus(scan)
	var tiles := GridContainer.new()
	tiles.columns = 1 if UI.is_compact(get_viewport().get_visible_rect().size) else 3
	tiles.add_theme_constant_override("h_separation", 8)
	tiles.add_theme_constant_override("v_separation", 8)
	card.add_child(tiles)
	var devices := {"trainer": trainer, "hr": Trainer.heart_rate, "controller": Trainer.controller}
	for slot in SLOTS:
		_device_tile(tiles, slot[0], slot[1], devices[slot[0]], bluetooth, held and slot[0] == "trainer")
	if bluetooth and not Trainer.found.is_empty():
		UI.label(card, tr("Each device shows in the tile it fits; pick it to connect. %d found nearby.") % Trainer.found.size(),
			"MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif bluetooth and Trainer.searched and not Trainer.scanning:
		UI.label(card, "No devices found", "SectionLabel")
		for tip in TIPS:
			UI.label(card, "· " + tr(tip), "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if bluetooth:
		var show_all := CheckButton.new()
		show_all.button_pressed = Trainer.show_all_devices
		show_all.toggled.connect(Trainer.set_show_all_devices)
		var holder := UI.setting_row(card, "Show all devices")
		holder.custom_minimum_size.x = 0
		holder.add_child(show_all)
		UI.label(card, "For devices that don't show up, for example on a Chromebook.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not trainer is SimulatedTrainer:
		UI.button(card, "Use the simulated trainer", Trainer.use_simulated).size_flags_horizontal = SIZE_SHRINK_BEGIN


## One slot's tile: its kind, the device (or the last one used), a badge for a real state, the devices found that
## fit it, then Reconnect, or Change and ✕. Scanning is the Scan switch's job alone.
func _device_tile(parent: Control, kind: String, title: String, device, bluetooth: bool, held: bool) -> void:
	var tile := UI.setting_block(parent)
	var connected: bool = device != null and device.state == "connected"
	var last: Dictionary = Trainer.remembered.get(kind, {})
	var head := UI.row(tile, 6)
	UI.icon(head, KIND_ICON[kind], UI.C.ok if connected else UI.C.muted, 20)
	var caption := UI.label(head, title, "MutedLabel")
	caption.uppercase = true
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	var shown: String = device.display_name if device else last.get("name", tr("Not connected"))
	var device_name := UI.label(tile, "", "HudLineLabel")
	device_name.text = shown
	device_name.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED  # a device's own name
	device_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	device_name.custom_minimum_size.x = 120
	if not device and not last:
		device_name.add_theme_color_override("font_color", UI.C.muted)
	if device:
		var badge := PanelContainer.new()
		badge.theme_type_variation = "HudInset"
		badge.size_flags_horizontal = SIZE_SHRINK_BEGIN
		tile.add_child(badge)
		UI.status(badge, "Connected" if connected else "Disconnected", "ok" if connected else "warn").uppercase = true
	elif last:
		UI.label(tile, "Last used", "MutedLabel")
	if connected and kind == "trainer":
		UI.label(tile, capability(device), "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if held:
		UI.status(tile, tr(BleDevice.HELD_TEXT), "warn").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not device and bluetooth:
		var ids := _fitting(kind)
		for id in ids.slice(0, 3):
			_found_row(tile, id, Trainer.found[id])
		if ids.size() > 3:
			_tile_button(tile, tr("%d more") % (ids.size() - 3), _open_picker.bind(kind))
	var actions := UI.row(tile, 6)
	if device:
		_tile_button(actions, "Change", _open_picker.bind(kind)).disabled = not bluetooth
		UI.icon_button(actions, "close", "Disconnect", Trainer.disconnect_kind.bind(kind))
	elif bluetooth and last:
		_tile_button(actions, "Reconnect", Trainer.scan.bind(kind))
	if actions.get_child_count() == 0:
		actions.queue_free()


## A tight button that takes the tile's width, so three tiles fit side by side.
func _tile_button(parent: Control, text: String, pressed: Callable) -> Button:
	var node := UI.button(parent, text, pressed)
	node.theme_type_variation = "HudButton"
	node.custom_minimum_size.x = 0
	node.size_flags_horizontal = SIZE_EXPAND_FILL
	return node


## The found devices that fit a slot (unnamed ones too for a trainer, when Show all devices lets them in).
func _fitting(kind: String) -> Array:
	var kinds := [kind, "unknown"] if kind == "trainer" else [kind]
	return Trainer.found_ids().filter(func(id): return Trainer.found[id].kind in kinds)


## The picker over the screen: only the devices that fit one slot, as the search finds them.
func _open_picker(kind: String) -> void:
	_picker_kind = kind
	_picker = UI.modal(self, PICK_TITLE[kind])
	_picker_list = VBoxContainer.new()
	_picker_list.add_theme_constant_override("separation", 6)
	_picker.body.add_child(_picker_list)
	_picker.body.move_child(_picker.buttons, -1)
	_picker.add_button("Close", "normal", Callable())
	_picker.tree_exited.connect(func(): _picker = null)
	if not Trainer.scanning:
		Trainer.search()  # its found_changed fills the list
	_fill_picker()


## Lists the found devices for the picker's slot (unnamed ones too for a trainer), and closes it once the one
## the rider picked is connected.
func _fill_picker() -> void:
	if _picker == null or _picker.has_meta("closing"):
		return
	var device = {"trainer": Trainer.trainer, "hr": Trainer.heart_rate, "controller": Trainer.controller}[_picker_kind]
	if _picker.has_meta("picked") and device and device.state == "connected":
		_picker.close()
		return
	for child in _picker_list.get_children():
		child.queue_free()
	var ids := _fitting(_picker_kind)
	if ids.is_empty() and Trainer.scanning:
		UI.label(_picker_list, "Wake it by turning the pedals, then pick it from the list.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif ids.is_empty():
		UI.label(_picker_list, "No devices found", "SectionLabel")
		for tip in TIPS:
			UI.label(_picker_list, "· " + tr(tip), "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.button(_picker_list, "Search again", Trainer.search)
	for id in ids:
		_found_row(_picker_list, id, Trainer.found[id]).pressed.connect(func(): _picker.set_meta("picked", true))


## "Riding": grade difficulty, virtual shifting, the trainer details fold and the supported trainers list.
func _riding(card: VBoxContainer, trainer, held: bool) -> void:
	_slider(card, "Grade difficulty", "How much of a road's gradient the trainer makes you feel on routes.", 0, 100, 5,
		Trainer.grade_difficulty * 100.0, func(v): return "%d %%" % v, func(v): Trainer.set_grade_difficulty(v / 100.0))
	if Trainer.controllable():  # the switch needs a trainer that takes commands; a Zwift Cog can't be detected
		_shifting(card)
	_trainer_details(card, trainer, held)
	var supported := UI.list_row(card, "Supported trainers", "", UI.go.bind(get_tree(), "supported_trainers"), false, "list")
	UI.icon(supported.get_child(0), "chevron", UI.C.muted, 20)


## The Virtual shifting switch, on by default.
func _shifting(card: VBoxContainer) -> void:
	var block := UI.setting_block(card)
	var line := UI.row(block, 8)
	var title := UI.label(line, "Virtual shifting")
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.size_flags_vertical = SIZE_SHRINK_CENTER
	var shifting := CheckButton.new()
	shifting.button_pressed = Trainer.virtual_shifting
	shifting.toggled.connect(Trainer.set_virtual_shifting)
	line.add_child(shifting)
	UI._menu_focus(shifting)
	UI.label(block, "For Zwift Cog and other single-speed bikes: whenever ERG is off, the app holds a virtual gear. Shift with a controller, the Up/Down keys or the HUD's gear buttons.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## A slider setting in its own block: its name, the slider and the value on one line, then a hint. text_of turns
## a slider value into the value shown; on_change gets each new value.
func _slider(parent: Control, title: String, hint: String, low: float, high: float, step: float, value: float,
		text_of: Callable, on_change: Callable) -> void:
	var block := UI.setting_block(parent)
	var line := UI.row(block, 12)
	UI.label(line, title).size_flags_vertical = SIZE_SHRINK_CENTER
	var shown := Label.new()
	var slider := UI.slider(line, value, step, func(v):
		shown.text = text_of.call(v)
		on_change.call(v))
	slider.min_value = low
	slider.max_value = high
	slider.set_value_no_signal(value)
	slider.custom_minimum_size.x = 80
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	shown.text = text_of.call(value)
	shown.theme_type_variation = "MetricLabel"
	shown.custom_minimum_size.x = 72  # "100 %" without the slider jumping
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(shown)
	UI.label(block, hint, "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## A whole-width flat button: type icon, name and type, then signal bars or "Connecting...".
func _found_row(parent: Control, id: String, entry: Dictionary) -> Button:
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
	return row


## Device signals can fire from inside a refresh's own calls; rebuilding once at the end of the frame is enough.
## A rebuild frees the focused row; focus the screen again so the keyboard keeps working.
func _keep_focus() -> void:
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
		UI._focus_first(self)


func _refresh_later(_text := "") -> void:
	if is_inside_tree():
		_refresh.call_deferred()


## The "Trainer details" fold, its summary on the row: spin-down calibration, trainer mass and max grade.
func _trainer_details(card: VBoxContainer, trainer, held: bool) -> void:
	var fold := UI.list_row(card, "Trainer details", "", func():
		_details_open = not _details_open
		_refresh())
	var chevron := UI.icon(fold.get_child(0), "chevron-down", UI.C.muted, 20)
	chevron.pivot_offset = Vector2(10, 10)
	chevron.rotation = PI if _details_open else 0.0
	if not _details_open:  # the summary under the row, so a long translated name is never cut
		UI.label(card, tr("trainer mass %s · max grade %d %%") % [_mass_text(Trainer.trainer_mass_kg).to_lower(), Trainer.max_grade],
			"MutedLabel")
		return
	if trainer is BleDevice and trainer.state == "connected" and trainer.controllable and not held:
		UI.button(card, "Calibrate", trainer.calibrate)
		if trainer.calibration:
			UI.status(card, trainer.calibration, "warn" if trainer.calibrating else "muted")
		UI.label(card, "Runs a spin-down so your trainer reads power right.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slider(card, "Trainer mass", "The rider and bike weight your trainer assumes, so climbs feel right for your real weight.",
		35, 150, 5, maxf(Trainer.trainer_mass_kg, 35), _mass_text, Trainer.set_trainer_mass)  # the first step is Off
	_slider(card, "Max grade", "Steeper roads are capped at this grade.", 5, 20, 1, Trainer.max_grade,
		func(v): return "%d %%" % v, Trainer.set_max_grade)


func _mass_text(kg: float) -> String:
	return tr("Off") if kg < 40 else "%d kg" % kg


static func capability(device) -> String:
	if device is SimulatedTrainer:
		return "Simulated: the Up/Down keys or − + set your cadence"
	return {"controllable trainer": "ERG and simulation supported", "power only": "Power only: you shift, the app reads your power",
		"heart rate": "Heart rate", "ride controller": "Shift and − + buttons"}.get(device.kind_label(), device.kind_label())
