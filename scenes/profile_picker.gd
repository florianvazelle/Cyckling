extends Control
## "Who's riding?": picks the active profile, or adds one. Opened at launch with 2+ profiles or as the first-run tour's
## first step (no Back then), and by the round rider button on Home.


func _ready() -> void:
	var box := UI.screen(self, "Who's riding?")
	var area := UI.scroll(box)  # scrolls in small windows, so the footer stays on screen
	area.size_flags_vertical = SIZE_EXPAND_FILL  # and stays centred in large ones
	var column := VBoxContainer.new()
	column.size_flags_vertical = SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 32)
	area.add_child(column)
	var room := MarginContainer.new()  # the focus ring reaches past a tile, and the scroll area would clip it
	for side in ["left", "right", "top"]:
		room.add_theme_constant_override("margin_" + side, 12)
	column.add_child(room)
	var tiles := HFlowContainer.new()  # all six on one line in large windows, wrapped in small ones
	tiles.alignment = FlowContainer.ALIGNMENT_CENTER
	tiles.add_theme_constant_override("h_separation", 28)
	tiles.add_theme_constant_override("v_separation", 20)
	room.add_child(tiles)
	var small := UI.is_compact(get_viewport().get_visible_rect().size)
	var made: Array[Button] = []
	for i in Profile.profiles.size():
		var p: Dictionary = Profile.profiles[i]
		var tile := UI.rider_tile(tiles, p.name.left(1).to_upper(), UI.RIDER_COLOURS[Profile.colour_of(i) % UI.RIDER_COLOURS.size()],
			p.name, tr("FTP %d") % Profile.value_of(p.id, "ftp_w"), func():
				Profile.use_profile(p.id)
				_leave())
		if p.id == Profile.active_id:
			tile.name = "Main"  # focused first, so Enter keeps the current rider
		made.append(tile)
	if Profile.profiles.size() < RiderProfile.MAX_PROFILES:
		made.append(UI.rider_tile(tiles, "+", null, tr("Add rider"), "", _new_rider))
	for tile in made:
		tile.get_parent().add_theme_constant_override("separation", 12)  # the name clears the focus ring
		if small:
			tile.custom_minimum_size = Vector2(88, 88)
			tile.add_theme_font_size_override("font_size", 52)
	if FirstRunTour.step:  # the tour's first step: no way out but a rider, so no Back and no Esc
		var step := UI.label(column, "", "MutedLabel")
		step.text = FirstRunTour.progress("account")
		step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.move_child(step, 0)
		return
	var manage := UI.button(column, "Manage profiles", UI.go.bind(get_tree(), "profile_screen"))
	manage.size_flags_horizontal = SIZE_SHRINK_CENTER
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))


## Home, or the tour's next step.
func _leave() -> void:
	if FirstRunTour.step:
		FirstRunTour.go_next(get_tree())
	else:
		UI.go(get_tree(), "main_menu")


## The "New rider" modal: a tile preview that follows the name and colour, the name, a colour, then FTP and
## weight, both optional. Save adds the profile and opens Home for them; a refused value keeps the form open.
func _new_rider() -> void:
	var window := get_viewport().get_visible_rect().size
	var small := UI.is_compact(window)  # a short window drops the intro line and scrolls the form
	var m := UI.modal(self, "New rider", "" if small else "Add a profile for someone who rides on this trainer.")
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 14)
	form.size_flags_horizontal = SIZE_EXPAND_FILL
	var holder: Control = form
	if small:
		holder = ScrollContainer.new()
		holder.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		holder.custom_minimum_size.y = maxf(window.y - 180.0, 80.0)  # the title band, margins and buttons keep the rest
		holder.add_child(form)
	m.body.add_child(holder)
	m.body.move_child(holder, m.buttons.get_index())
	var pick := {"colour": Profile.profiles.size() % UI.RIDER_COLOURS.size()}  # a dictionary, so the lambdas share it
	var top := UI.row(form, 16)
	var preview := UI.rider_tile(top, "?", UI.RIDER_COLOURS[pick.colour], "", "", func(): pass)
	preview.custom_minimum_size = Vector2(84, 84)
	preview.add_theme_font_size_override("font_size", 52)
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	preview.focus_mode = FOCUS_NONE
	var name_input := UI.field(top, "Name", "Rider name", "")
	name_input.max_length = RiderProfile.NAME_MAX
	name_input.text_changed.connect(func(text: String):
		UI.paint_tile(preview, text.strip_edges().left(1).to_upper() if text.strip_edges() else "?", UI.RIDER_COLOURS[pick.colour]))
	UI.label(form, "Colour", "MutedLabel")
	var swatches := UI.row(form, 12)
	for i in UI.RIDER_COLOURS.size():
		UI.swatch(swatches, UI.RIDER_COLOURS[i], i == pick.colour, func():
			pick.colour = i
			for j in swatches.get_child_count():
				swatches.get_child(j).set_pressed_no_signal(j == i)
			name_input.text_changed.emit(name_input.text))
	form.add_child(HSeparator.new())
	var values := UI.row(form, 24)
	var ftp := UI.field(values, "FTP (optional)", str(RiderProfile.DEFAULTS.ftp_w), "W")
	var weight := UI.field(values, "Weight (optional)", "%.0f" % Profile.weight_to_display(RiderProfile.DEFAULTS.weight_kg),
		Profile.weight_unit())
	var hint := UI.label(form, "Don't know your FTP? Leave it empty and take the ramp test later to measure it.", "MutedLabel")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 360
	var error := UI.error_label(form)
	var save := func():
		var given := {}
		if ftp.text.strip_edges():
			given.ftp_w = ftp.text.to_float()  # text that is not a number reads 0, which the range refuses
		if weight.text.strip_edges():
			given.weight_kg = Profile.weight_from_display(weight.text.to_float())
		error.text = Profile.add_profile(name_input.text, pick.colour, given)
		if error.text == "":
			m.close()
			_leave()
	for input in [name_input, ftp, weight]:
		input.text_submitted.connect(func(_text): save.call())
	m.add_button("Cancel", "normal", Callable())
	m.add_button("Save rider", "primary", save, false)
	name_input.grab_focus.call_deferred()  # after add_button's own focus, so typing starts in the name

