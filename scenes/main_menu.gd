extends Control
## Entry screen. On launch it starts the first-run tour (FirstRunTour) or asks who is riding when there are 2+ profiles, reports a reset profile and offers
## to recover the active profile's unfinished ride.

static var _asked := false

var _menu: VBoxContainer
var _wordmark: Label
var _tagline: Label
var _corner_top: VBoxContainer
var _corner_bottom: HBoxContainer
var _hints: HBoxContainer
var _who: BoxContainer
var _pill: Button
var _pill_text := ""
var _pill_gear: TextureRect  # the cassette marker: virtual shifting is on
const GEAR_ROOM := 36  # the cassette and the › after the name


func _ready() -> void:
	if not _asked and not Bench.requested():  # the bench opens the ride itself
		_asked = true
		if not Profile.toured:
			FirstRunTour.step = "account"
		if FirstRunTour.step or Profile.profiles.size() > 1:
			UI.go.call_deferred(get_tree(), "profile_picker")  # the root is still adding us, so it cannot take the cover yet
			return
	_asked = true
	Audio.play_music("menu")
	UI.screen(self, "", false)
	var picture := TextureRect.new()
	picture.texture = load("res://assets/ui/home_bg.jpg")
	picture.set_anchors_preset(PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(picture)
	var vignette := TextureRect.new()  # dark edges, a clearer centre for the menu
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.1, 1.1)
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(UI.C.bg, 0.35))
	fade.gradient.set_color(1, Color(UI.C.bg, 0.9))
	vignette.texture = fade
	vignette.set_anchors_preset(PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(vignette)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 10)
	add_child(_menu)
	_wordmark = UI.label(_menu, "Roulibrr", "TitleLabel")
	_wordmark.uppercase = true
	_wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wordmark.add_theme_color_override("font_shadow_color", UI.C.brand_dark)
	_wordmark.add_theme_constant_override("shadow_offset_y", 5)
	_tagline = UI.label(_menu, "Indoor cycling, fully offline.", "MutedLabel")
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var saved := RideHistory.list().size()
	if Profile.ftp_nudge_due(saved) and FirstRunTour.step != "ftp":
		_ftp_nudge(_menu, saved)
	UI.menu_button(_menu, "Ride", UI.go.bind(get_tree(), "free_ride"), true)
	UI.menu_button(_menu, "Workouts", UI.go.bind(get_tree(), "workouts_screen"), false, str(WorkoutLibrary.entries().size()))
	UI.menu_button(_menu, "Routes", UI.go.bind(get_tree(), "routes_screen"), false, str(RouteLibrary.list().size()))
	UI.menu_button(_menu, "History", UI.go.bind(get_tree(), "history_screen"), false, str(saved))
	UI.menu_button(_menu, "My rider", UI.go.bind(get_tree(), "my_rider"))
	_corner_top = VBoxContainer.new()  # the device pill, then who is riding
	_corner_top.add_theme_constant_override("separation", 8)
	add_child(_corner_top)
	_device_row(_corner_top)
	var who := BoxContainer.new()  # a row, or a column in small windows (see _fit)
	who.alignment = BoxContainer.ALIGNMENT_END
	who.add_theme_constant_override("separation", 8)
	who.size_flags_horizontal = SIZE_SHRINK_END
	_corner_top.add_child(who)
	_who = who
	UI.button(who, "Profile", UI.go.bind(get_tree(), "profile_screen"))
	UI.button(who, "Devices", UI.go.bind(get_tree(), "devices_screen"))
	var index := Profile.profiles.map(func(p): return p.id).find(Profile.active_id)
	UI.avatar(who, Profile.active_name(), UI.go.bind(get_tree(), "profile_picker"),
		UI.RIDER_COLOURS[Profile.colour_of(index) % UI.RIDER_COLOURS.size()])
	_corner_bottom = UI.row(self, 12)
	UI.button(_corner_bottom, "Try the demo", _demo_card)
	UI.button(_corner_bottom, "Credits", UI.go.bind(get_tree(), "credits"))
	UI.button(_corner_bottom, "User guide", OS.shell_open.bind("https://roulibrr.com/docs/"))
	var version := UI.label(_corner_bottom, "v" + str(ProjectSettings.get_setting("application/config/version", "0.1")), "MutedLabel")
	version.size_flags_vertical = SIZE_SHRINK_CENTER
	_hints = UI.row(self, 8)  # the keys, as the references show their pad buttons
	UI.keycap(_hints, "Enter")
	UI.label(_hints, "Select", "MutedLabel").size_flags_vertical = SIZE_SHRINK_CENTER
	_hints.visible = not DisplayServer.is_touchscreen_available()
	resized.connect(_fit)
	_fit()
	if Graphics.install_hint_due():
		_install_hint()
	if Profile.reset_message:
		UI.modal(self, "Profile reset", Profile.reset_message).add_button("OK", "primary", Callable())
		Profile.reset_message = ""
	if Recorder.has_unfinished():
		_offer_recovery()
	if FirstRunTour.step == "ftp":
		_ftp_step(saved)


## Large windows: the menu in the centre, the device pill and rider top right, demo and credits bottom right,
## key hints bottom left. Small windows: the menu moves left and shrinks so the corners keep their room.
func _fit() -> void:
	var compact := UI.is_compact(size)
	var gutter := 16.0 if compact else 24.0
	_wordmark.add_theme_font_size_override("font_size", 40 if compact else 76)
	_tagline.visible = not compact
	_menu.add_theme_constant_override("separation", 6 if compact else 10)
	for b in _menu.get_children():
		if b is Button:
			b.custom_minimum_size.y = UI.MIN_TOUCH if compact else 58.0
			b.add_theme_font_size_override("font_size", 22 if compact else 28)
	_who.vertical = compact
	_pill.text = ("" if _pill_gear else "›") if compact else _pill_text  # the icon, green or grey, still says whether a trainer is on
	var width := 240.0 if compact else 400.0
	if compact:
		_menu.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT, PRESET_MODE_MINSIZE, gutter)
	else:
		_menu.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	_menu.custom_minimum_size.x = width
	_menu.reset_size()
	_menu.position = Vector2(gutter + 4.0 if compact else (size.x - width) / 2.0, (size.y - _menu.get_combined_minimum_size().y) / 2.0)
	_corner_top.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, gutter)
	_corner_bottom.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, gutter)
	_hints.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT, PRESET_MODE_MINSIZE, gutter)
	_hints.visible = not compact and not DisplayServer.is_touchscreen_available()


## "Your FTP is still the default" with Ramp test and Later; either answer hides it for 5 more rides.
func _ftp_nudge(parent: Control, saved: int) -> void:
	var card := UI.card(parent)
	var edge := UI.box(Color(UI.C.panel, 0.92), UI.NONE, UI.RADIUS, 11, 0.0, true)
	edge.border_color = UI.C.accent  # a yellow edge: it points at a choice, but isn't the screen's main action
	edge.border_width_left = 4
	card.get_parent().add_theme_stylebox_override("panel", edge)
	UI.label(card, "Your FTP is still the default")
	var buttons := UI.row(card, 8)
	UI.button(buttons, "Ramp test (20 min)", func():
		Profile.ftp_nudge_answered(saved)
		WorkoutLibrary.select_template("ramp-test")
		UI.go(get_tree(), "free_ride"))
	UI.button(buttons, "Later", func():
		Profile.ftp_nudge_answered(saved)
		UI.fade_visible(card.get_parent(), false))


## The tour's last step: the ramp test or Later. It ends the tour, and counts as an answer to the FTP card.
func _ftp_step(saved: int) -> void:
	FirstRunTour.step = ""
	Profile.ftp_nudge_answered(saved)
	var m := UI.modal(self, "Measure your FTP", "Your FTP sets your training zones. A 20-minute ramp test measures it; you can take it later from Workouts.")
	var step := UI.label(m.body, "", "MutedLabel")
	step.text = FirstRunTour.progress("ftp")
	m.body.move_child(step, 0)
	m.add_button("Later", "normal", Callable())
	m.add_button("Ramp test (20 min)", "primary", func():
		WorkoutLibrary.select_template("ramp-test")
		UI.go(get_tree(), "free_ride"))


## Web only: how to install the app, on at most 3 launches; × hides it for good.
func _install_hint() -> void:
	Graphics.set_value("install_hint_shown", Graphics.settings.install_hint_shown + 1)
	var hint := UI.row(self, 8)
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 16)
	UI.label(hint, "Install Roulibrr as an app: open your browser menu and choose Install.", "MutedLabel").size_flags_vertical = SIZE_SHRINK_CENTER
	UI.square_button(hint, "×", func():
		Graphics.set_value("install_hint_shown", GraphicsService.INSTALL_HINT_LAUNCHES)
		hint.queue_free())


## The demo choice: free ride, a workout or a climb, on the simulated trainer, never saved.
func _demo_card() -> void:
	var m := UI.modal(self, "Try the demo", "15 minutes on the simulated trainer, pedalling on its own.")
	var choice := ["free"]
	var rows := {}
	var place := m.buttons.get_index()  # the choices go above the buttons
	for key in Demo.CHOICES:
		rows[key] = UI.chip(m.body, Demo.CHOICES[key], key == choice[0], func(_on):
			choice[0] = key
			for other in rows:
				rows[other].set_pressed_no_signal(other == key))
		rows[key].alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows[key].focus_mode = FOCUS_ALL
		m.body.move_child(rows[key], place)
		place += 1
	m.body.move_child(UI.label(m.body, "Nothing is saved.", "MutedLabel"), place)
	m.add_button("Cancel", "normal", Callable())
	m.add_button("Start demo", "primary", func(): Demo.start(get_tree(), choice[0]))


## A pill: "KICKR CORE, heart rate ›" in green when connected, otherwise a nudge to the devices screen.
## With virtual shifting on, a cassette icon sits before the ›, in small windows too.
func _device_row(parent: Control) -> void:
	var names := []
	for device in [Trainer.trainer, Trainer.heart_rate]:
		if device and device.state == "connected":
			names.append(tr(device.display_name))
	var shifting := names.size() > 0 and Trainer.virtual_shifting and Trainer.controllable()
	var text := "%s  ›" % ", ".join(names) if names else tr("No trainer connected") + "  ›"
	var button := UI.button(parent, text.trim_suffix("  ›") if shifting else text, UI.go.bind(get_tree(), "devices_screen"))
	_pill = button
	_pill_text = button.text
	button.tooltip_text = text + ("\n" + tr("Virtual shifting") if shifting else "")
	button.size_flags_horizontal = SIZE_SHRINK_END
	button.icon = load("res://assets/ui/icons/trainer.svg")
	button.expand_icon = false
	var tint: Color = UI.C.ok if names else UI.C.muted
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, tint)
		button.add_theme_color_override(state.replace("font", "icon"), tint)
	button.add_theme_constant_override("icon_max_width", 20)
	for state in ["normal", "hover", "pressed"]:
		var box := UI.box(Color(UI.C.panel, 0.85), UI.NONE, 22)
		if shifting:
			box.content_margin_right += GEAR_ROOM  # the text's › moves left of the cassette
		button.add_theme_stylebox_override(state, box)
	_pill_gear = null
	if shifting:  # the cassette, then the ›, in the room kept at the right
		var tail := HBoxContainer.new()
		tail.add_theme_constant_override("separation", 6)
		tail.mouse_filter = MOUSE_FILTER_IGNORE
		button.add_child(tail)
		_pill_gear = UI.icon(tail, "gears", tint, 18)
		var chevron := Label.new()
		chevron.text = "›"
		chevron.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		chevron.add_theme_font_override("font", button.get_theme_font("font"))
		chevron.add_theme_font_size_override("font_size", button.get_theme_font_size("font_size"))
		chevron.add_theme_color_override("font_color", tint)
		tail.add_child(chevron)
		tail.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT, PRESET_MODE_MINSIZE, 14)


func _offer_recovery() -> void:
	var ride := Recorder.recover()
	if ride.is_empty():
		UI.modal(self, "Unfinished ride", "An unfinished ride was found but it can't be read, so it was discarded.") \
			.add_button("OK", "primary", Callable())
		Recorder.discard_current()
		return
	# Closing without choosing (Esc) keeps the file, so it is offered again next launch.
	var m := UI.modal(self, "Unfinished ride", tr("An unfinished ride of about %d min was found.") % roundi(ride.summary.moving_time / 60.0))
	m.add_button("Discard", "danger", Recorder.discard_current)
	m.add_button("Save", "normal", func():
		var err := RideHistory.save(ride)
		if err == OK:
			Recorder.discard_current()
		else:
			push_error("Cannot save recovered ride: %s" % error_string(err)))
	m.add_button("Continue", "primary", _continue.bind(ride))


## Back to the ride screen in the same place: same workout position, route and distance, paused until the rider pedals.
func _continue(ride: Dictionary) -> void:
	var workout: Dictionary = ride.get("workout", {})
	WorkoutLibrary.selected = {"name": workout.name, "template": workout.get("template", ""), "segments": workout.segments} if workout else {}
	RouteLibrary.selected_id = ride.get("route_id", "")
	RouteLibrary.selected = RouteLibrary.load_route(RouteLibrary.selected_id) if RouteLibrary.selected_id else null
	Recorder.continue_ride(ride)
	UI.go(get_tree(), "free_ride")
