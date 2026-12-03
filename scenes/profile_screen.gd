extends Control
## Edits the active profile (name, rider values, sound) and deletes it. Each field is checked and saved when the user leaves it or presses Enter.

const FIELDS := ["weight_kg", "ftp_w", "bike_kg", "max_hr"]
const LANGUAGES := ["auto", "en", "fr"]

var _inputs := {}
var _labels := {}
var _error: Label


func _ready() -> void:
	var box := UI.screen(self, "Profile")
	var list := UI.scroll(box, 6)
	UI.section(list, "Rider")
	UI.label(list, "Stored only on this device. FTP sets every workout target.", "MutedLabel")
	var name_input := LineEdit.new()
	name_input.text = Profile.active_name()
	name_input.max_length = RiderProfile.NAME_MAX
	name_input.custom_minimum_size = Vector2(160, UI.MIN_TOUCH)
	name_input.size_flags_horizontal = SIZE_EXPAND_FILL
	name_input.text_submitted.connect(func(_text): _rename(name_input))
	name_input.focus_exited.connect(_rename.bind(name_input))
	UI.setting_row(list, "Name").add_child(name_input)
	for key in FIELDS:
		var holder := UI.setting_row(list, "")
		_labels[key] = holder.get_parent().get_child(0)
		var input := LineEdit.new()
		input.custom_minimum_size = Vector2(160, UI.MIN_TOUCH)
		input.size_flags_horizontal = SIZE_EXPAND_FILL
		input.text_submitted.connect(func(_text): _apply(key))
		input.focus_exited.connect(_apply.bind(key))
		holder.add_child(input)
		_inputs[key] = input
	var units := OptionButton.new()
	units.add_item("Metric")
	units.add_item("Imperial")
	units.selected = 1 if Profile.imperial() else 0
	units.size_flags_horizontal = SIZE_EXPAND_FILL
	units.item_selected.connect(func(index): Profile.set_value("units", ["metric", "imperial"][index]); _refresh())
	UI.setting_row(list, "Units").add_child(units)
	var language := OptionButton.new()
	language.add_item("Automatic")
	language.add_item("English")
	language.add_item("Français")
	language.selected = LANGUAGES.find(Profile.data.language)
	language.size_flags_horizontal = SIZE_EXPAND_FILL
	language.item_selected.connect(func(index):
		Profile.set_value("language", LANGUAGES[index])
		UI.go(get_tree(), "profile_screen"))  # rebuilds every label in the new language
	UI.setting_row(list, "Language").add_child(language)
	_error = UI.error_label(list)
	if Profile.profiles.size() > 1:
		UI.button(UI.setting_row(list, "Delete this profile"), "Delete profile", func():
			UI.confirm(self, tr("Delete %s? Their rides and settings are deleted too.") % Profile.active_name(), "Delete", func():
				Profile.delete_profile()
				UI.go(get_tree(), "profile_picker" if Profile.profiles.size() > 1 else "main_menu")))
	settings(list)
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))
	_refresh()


## Sound, then graphics and display. The ride screen shows them too, under Settings. list must be in the tree.
static func settings(list: Control) -> void:
	UI.section(list, "Sound")
	for kind in ["music", "ambient", "cues"]:
		var slider := UI.slider(UI.setting_row(list, kind.capitalize()), Audio.settings[kind] * 100.0, 5,
			func(v): Audio.set_volume(kind, v / 100.0))
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.custom_minimum_size.x = 0
	UI.setting_row(list, "Mute").add_child(_switch(Audio.settings.mute, Audio.set_mute))
	_graphics_card(list)


## A switch without its own text: the setting's row names it.
static func _switch(on: bool, toggled: Callable) -> CheckButton:
	var node := CheckButton.new()
	node.button_pressed = on
	node.toggled.connect(toggled)
	return node


## Graphics presets, Pick for this computer, the FPS counter and (not on Android) full screen.
static func _graphics_card(list: Control) -> void:
	UI.section(list, "Graphics & display")
	var chips_row := UI.setting_row(list, "Quality")
	var chips := {}
	var choose := func(level: String):
		Graphics.set_preset(level)
		for other in chips:
			chips[other].set_pressed_no_signal(other == level)
	for level in GraphicsService.LEVELS:
		chips[level] = UI.chip(chips_row, GraphicsService.NAMES[level], Graphics.settings.preset == level, func(_on): choose.call(level))
	UI.button(UI.setting_row(list, "Best quality this computer runs smoothly"), "Pick for this computer", func():
		choose.call(GraphicsService.pick(GraphicsService.platform_features(), RenderingServer.get_video_adapter_name())))
	UI.setting_row(list, "FPS counter").add_child(_switch(Graphics.settings.fps_counter, func(on): Graphics.set_value("fps_counter", on)))
	UI.setting_row(list, "Reduce motion").add_child(_switch(Profile.data.reduce_motion, func(on): Profile.set_value("reduce_motion", on)))
	if OS.has_feature("android"):  # already immersive
		return
	var fullscreen := _switch(_is_fullscreen(), Graphics.set_fullscreen)
	UI.setting_row(list, "Full screen").add_child(fullscreen)
	var sync := _sync_fullscreen.bind(fullscreen)
	var viewport := list.get_viewport()
	viewport.size_changed.connect(sync)
	fullscreen.tree_exiting.connect(func(): viewport.size_changed.disconnect(sync))


static func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## Leaving full screen by Esc (browser) or the window manager turns the switch off.
static func _sync_fullscreen(fullscreen: CheckButton) -> void:
	if fullscreen.button_pressed and not _is_fullscreen():
		fullscreen.set_pressed_no_signal(false)
		Graphics.set_value("fullscreen", false)


func _rename(input: LineEdit) -> void:
	_error.text = Profile.rename_profile(input.text)
	if _error.text:
		input.text = Profile.active_name()


func _refresh() -> void:
	var w := Profile.weight_unit()
	var names := {"weight_kg": tr("Rider weight (%s)") % w, "ftp_w": "FTP (W)", "bike_kg": tr("Bike weight (%s)") % w,
		"max_hr": "Max heart rate (bpm, optional)"}
	for key in FIELDS:
		_labels[key].text = names[key]
		_inputs[key].text = _display(key)


func _display(key: String) -> String:
	var value = Profile.data[key]
	if value == null:
		return ""
	if key in ["weight_kg", "bike_kg"]:
		return "%.1f" % Profile.weight_to_display(value)
	return str(value)


func _apply(key: String) -> void:
	var text: String = _inputs[key].text.strip_edges()
	var error := ""
	if text == "" and key == "max_hr":
		error = Profile.set_value(key, null)
	elif not text.is_valid_float():
		error = tr("%s must be a number.") % tr(RiderProfile.LABELS[key])
	elif key in ["weight_kg", "bike_kg"]:
		error = Profile.set_value(key, Profile.weight_from_display(text.to_float()))
	else:
		error = Profile.set_value(key, text.to_float())
	_error.text = error
	_inputs[key].text = _display(key)  # shows the saved value, which is the old one when refused
