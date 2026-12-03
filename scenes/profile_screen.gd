extends Control
## Edits the active profile under three tabs in the title band, with no card around them: the rider (name, values, units,
## language, Delete), sound, and graphics and display. Each field is checked and saved when the user leaves it or
## presses Enter, so Done only leaves.

const FIELDS := ["weight_kg", "bike_kg", "ftp_w", "max_hr"]
const UNITS := {"ftp_w": "W", "max_hr": "bpm"}  # the weights take the rider's unit, see _refresh
const LANGUAGES := ["auto", "en", "fr"]

var _inputs := {}
var _error: Label


func _ready() -> void:
	var box := UI.screen(self, "Profile")
	var band: HBoxContainer = box.get_child(0).get_child(0)
	var heading: Label = band.get_child(0)
	heading.size_flags_horizontal = SIZE_FILL  # the tabs follow the title
	heading.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	heading.clip_text = false
	var area := UI.scroll(box, 6)
	var center := CenterContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	area.add_child(center)
	var card := VBoxContainer.new()  # no card: the tab already names what is under it
	center.add_child(card)
	card.custom_minimum_size.x = minf(660.0, get_viewport().get_visible_rect().size.x - 64.0)
	var tabs := {"rider": VBoxContainer.new(), "sound": VBoxContainer.new(), "graphics": VBoxContainer.new()}
	for key in tabs:
		tabs[key].add_theme_constant_override("separation", 10)
		tabs[key].visible = key == "rider"
		card.add_child(tabs[key])
	UI.band_tabs(band, [["rider", "Rider"], ["sound", "Sound"], ["graphics", "Graphics"]], "rider", func(key):
		for other in tabs:
			tabs[other].visible = other == key)
	_rider_card(tabs.rider)
	sound_card(tabs.sound, false)
	_graphics_card(tabs.graphics, false)
	var leave := UI.go.bind(get_tree(), "main_menu")
	UI.footer(box, leave, "Done", leave)
	_refresh()


## The rider's tile, name and values, the FTP test, units and language, then Delete when another profile exists.
func _rider_card(list: VBoxContainer) -> void:
	var head := UI.row(list, 12)
	var index := Profile.profiles.map(func(p): return p.id).find(Profile.active_id)
	var tile := UI.rider_tile(head, Profile.active_name().left(1).to_upper(),
		UI.RIDER_COLOURS[Profile.colour_of(index) % UI.RIDER_COLOURS.size()], "", "", func(): pass)
	tile.custom_minimum_size = Vector2(52, 52)
	tile.add_theme_font_size_override("font_size", 34)
	tile.mouse_filter = MOUSE_FILTER_IGNORE
	tile.focus_mode = FOCUS_NONE
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	head.add_child(titles)
	UI.section(titles, "Rider")
	UI.label(titles, "Stored only on this device.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(head, "Switch rider", UI.go.bind(get_tree(), "profile_picker"))
	var name_input := UI.field(list, "Name", "")
	name_input.text = Profile.active_name()
	name_input.max_length = RiderProfile.NAME_MAX
	name_input.text_submitted.connect(func(_text): _rename(name_input))
	name_input.focus_exited.connect(_rename.bind(name_input))
	for pair in [["weight_kg", "bike_kg"], ["ftp_w", "max_hr"]]:
		var line := UI.row(list, 12)
		for key in pair:
			var input := UI.field(line, RiderProfile.LABELS[key], "optional" if key == "max_hr" else "", UNITS.get(key, "kg"))
			input.text_submitted.connect(func(_text): _apply(key))
			input.focus_exited.connect(_apply.bind(key))
			_inputs[key] = input
	UI.list_row(list, "Take the FTP test", "FTP sets every workout target", func():
		WorkoutLibrary.select_template("ramp-test")
		UI.go(get_tree(), "free_ride"), false, "bolt")
	var prefs := UI.row(list, 12)
	var units := VBoxContainer.new()
	units.size_flags_horizontal = SIZE_EXPAND_FILL
	prefs.add_child(units)
	UI.label(units, "Units", "MutedLabel")
	UI.segments(units, [["metric", "Metric"], ["imperial", "Imperial"]], Profile.data.units, func(value):
		Profile.set_value("units", value)
		_refresh())
	var languages := VBoxContainer.new()
	languages.size_flags_horizontal = SIZE_EXPAND_FILL
	prefs.add_child(languages)
	UI.label(languages, "Language", "MutedLabel")
	var language := OptionButton.new()
	language.add_item("Automatic")
	language.add_item("English")
	language.add_item("Français")
	language.selected = LANGUAGES.find(Profile.data.language)
	language.item_selected.connect(func(i):
		Profile.set_value("language", LANGUAGES[i])
		UI.go(get_tree(), "profile_screen"))  # rebuilds every label in the new language
	languages.add_child(language)
	_error = UI.error_label(list)
	if Profile.profiles.size() > 1:
		var delete := UI.button(list, "Delete profile", func():
			UI.confirm(self, tr("Delete %s? Their rides and settings are deleted too.") % Profile.active_name(), "Delete", func():
				Profile.delete_profile()
				UI.go(get_tree(), "profile_picker" if Profile.profiles.size() > 1 else "main_menu")), "trash")
		delete.theme_type_variation = "DangerButton"
		delete.size_flags_horizontal = SIZE_SHRINK_BEGIN


## Sound, then graphics and display, in one list: the ride screen shows them under Settings. list must be in the tree.
static func settings(list: Control) -> void:
	sound_card(list)
	_graphics_card(list)


## Music, ambient and cue volumes, each with its value, and Mute; the Sound heading unless heading is false.
static func sound_card(list: Control, heading := true) -> void:
	if heading:
		UI.section(list, "Sound")
	for kind in ["music", "ambient", "cues"]:
		var holder := _row(list, kind.capitalize())
		holder.custom_minimum_size.x = 170
		var value := UI.label(holder, str(roundi(Audio.settings[kind] * 100.0)), "HudLineLabel")
		value.custom_minimum_size.x = 34  # "100" without the slider jumping
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var slider := UI.slider(holder, Audio.settings[kind] * 100.0, 5, func(v):
			value.text = str(roundi(v))
			Audio.set_volume(kind, v / 100.0))
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.custom_minimum_size.x = 0
		holder.move_child(slider, 0)
	_row(list, "Mute").add_child(_switch(Audio.settings.mute, Audio.set_mute))


## A setting_row whose control column is only as wide as its control, so three columns fit side by side.
static func _row(list: Control, text: String) -> HBoxContainer:
	var holder := UI.setting_row(list, text)
	holder.custom_minimum_size.x = 0
	return holder


## A switch without its own text: the setting's row names it.
static func _switch(on: bool, toggled: Callable) -> CheckButton:
	var node := CheckButton.new()
	node.button_pressed = on
	node.toggled.connect(toggled)
	return node


## Graphics presets, Pick for this computer, the FPS counter and (not on Android) full screen; the heading unless
## heading is false.
static func _graphics_card(list: Control, heading := true) -> void:
	if heading:
		UI.section(list, "Graphics & display")
	UI.label(list, "Quality", "MutedLabel")
	var quality := UI.segments(list, GraphicsService.LEVELS.map(func(level): return [level, GraphicsService.NAMES[level]]),
		Graphics.settings.preset, Graphics.set_preset)
	UI.list_row(list, "Pick for this computer", "", func():
		var level: String = GraphicsService.pick(GraphicsService.platform_features(), RenderingServer.get_video_adapter_name())
		Graphics.set_preset(level)
		UI.select_segment(quality, level))
	UI.label(list, "Best quality this computer runs smoothly", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_row(list, "FPS counter").add_child(_switch(Graphics.settings.fps_counter, func(on): Graphics.set_value("fps_counter", on)))
	_row(list, "Reduce motion").add_child(_switch(Profile.data.reduce_motion, func(on): Profile.set_value("reduce_motion", on)))
	if OS.has_feature("android"):  # already immersive
		return
	var fullscreen := _switch(_is_fullscreen(), Graphics.set_fullscreen)
	_row(list, "Full screen").add_child(fullscreen)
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
	for key in FIELDS:
		_inputs[key].text = _display(key)
		if key in ["weight_kg", "bike_kg"]:
			_inputs[key].get_child(0).text = Profile.weight_unit()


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
