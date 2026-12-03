class_name RideCard
extends Control
## The shareable ride card: title, date, up to 4 chosen numbers and the wordmark, in one of 3 looks.
## Laid out at 540 px and rendered at 2x into a 1080×1080 PNG, made on the device with no upload.

const LAYOUT := 540
const IMAGE := 1080
const MAX_NUMBERS := 4
## Number key: [caption, unit].
const NUMBERS := {"distance": ["Distance", ""], "moving_time": ["Moving time", ""], "avg_power": ["Average power", "W"],
	"tss": ["Training load", "TSS"], "np": ["Normalized power", "W"], "avg_hr": ["Average heart rate", "bpm"],
	"avg_cadence": ["Average cadence", "rpm"], "max_power": ["Max power", "W"], "cookies": ["Cookies", ""]}
## The report's 4 big numbers.
const DEFAULT := ["distance", "moving_time", "avg_power", "tss"]
const LOOKS := {"dark": "Dark", "light": "Light", "chart": "Chart"}
const LIGHT := {"bg": Color("f3ece4"), "text": Color("1c1613"), "muted": Color("6b5a4c")}


## The numbers this ride has, in display order.
static func numbers(ride: Dictionary) -> Array:
	return NUMBERS.keys().filter(func(key):
		return RideRewards.count(ride.summary.distance) >= 1 if key == "cookies" else ride.summary.get(key) != null)


static func default_selection(ride: Dictionary) -> Array:
	var offered := numbers(ride)
	return DEFAULT.filter(func(key): return key in offered)


## Turns a number on or off; a 5th is refused.
static func toggle(selected: Array, key: String) -> Array:
	if key in selected:
		return selected.filter(func(k): return k != key)
	return selected + [key] if selected.size() < MAX_NUMBERS else selected


## [value, unit] of a number, formatted like the report.
static func value(ride: Dictionary, key: String) -> Array:
	var s: Dictionary = ride.summary
	match key:
		"distance":
			var profile = Engine.get_main_loop().root.get_node("Profile")
			return Array(profile.format_distance(s.distance).split(" "))
		"moving_time":
			return [RiderProfile.format_duration(s.moving_time), ""]
		"cookies":
			return [str(RideRewards.count(s.distance)), ""]
	return [UI.num(s[key]), NUMBERS[key][1]]


func build(ride: Dictionary, keys: Array, look: String) -> void:
	for child in get_children():
		child.free()
	theme = UI.theme()
	size = Vector2(LAYOUT, LAYOUT)
	var light := look == "light"
	var bg := ColorRect.new()
	bg.color = LIGHT.bg if light else UI.C.panel
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	if look == "chart":
		var strip := PowerStrip.new()
		strip.window_s = 0
		strip.ftp = int(ride.ftp)
		strip.power = ride.samples.power
		strip.set_anchors_preset(PRESET_FULL_RECT)
		strip.modulate.a = 0.35
		add_child(strip)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)
	var page := VBoxContainer.new()
	margin.add_child(page)
	UI.label(page, HudFormat.date_line(int(ride.start)), "MutedLabel")
	var title := UI.label(page, RideHistory.title(ride), "TitleLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(gap)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 24)
	page.add_child(grid)
	for key in keys:
		var shown := value(ride, key)
		var m := UI.metric(grid, NUMBERS[key][0], shown[1])
		m.set_value(shown[0])
		m.value.add_theme_font_size_override("font_size", 52)
		m.value.add_theme_color_override("font_color", LIGHT.text if light else UI.C.accent)
	var gap2 := Control.new()
	gap2.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(gap2)
	var mark := UI.label(page, "Cyckling", "SectionLabel")
	mark.add_theme_color_override("font_color", UI.C.accent)
	if light:
		for label in find_children("*", "Label", true, false):
			if not label.has_theme_color_override("font_color"):
				label.add_theme_color_override("font_color", LIGHT.muted if label.theme_type_variation == "MutedLabel" else LIGHT.text)


## The Share card over parent: preview, number and look chips, Cancel and Save image.
static func open_share(parent: Control, ride: Dictionary, on_error: Callable) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(UI.C.bg, 0.7)
	overlay.set_anchors_preset(PRESET_FULL_RECT)
	parent.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := UI.card(center)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(IMAGE, IMAGE)
	viewport.size_2d_override = Vector2i(LAYOUT, LAYOUT)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	card.add_child(viewport)
	var ride_card := RideCard.new()
	viewport.add_child(ride_card)
	var state := {"keys": default_selection(ride), "look": "dark"}
	var redraw := func(): ride_card.build(ride, state.keys, state.look)
	redraw.call()
	var columns := UI.row(card, 16)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(240, 240)
	preview.size_flags_vertical = SIZE_SHRINK_BEGIN
	columns.add_child(preview)
	var controls := VBoxContainer.new()
	controls.custom_minimum_size.x = 400
	columns.add_child(controls)
	UI.label(controls, "Numbers (up to 4)", "MutedLabel")
	var chips := HFlowContainer.new()
	controls.add_child(chips)
	var number_chips := {}
	for key in numbers(ride):
		number_chips[key] = UI.chip(chips, NUMBERS[key][0], key in state.keys, func(_on):
			state.keys = toggle(state.keys, key)
			number_chips[key].set_pressed_no_signal(key in state.keys)  # a refused 5th stays off
			redraw.call())
	UI.label(controls, "Look", "MutedLabel")
	var looks := UI.row(controls, 8)
	var look_chips := {}
	for look in LOOKS:
		look_chips[look] = UI.chip(looks, LOOKS[look], look == state.look, func(_on):
			state.look = look
			for other in look_chips:
				look_chips[other].set_pressed_no_signal(other == look)
			redraw.call())
	var buttons := UI.row(controls, 8)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	UI.button(buttons, "Cancel", overlay.queue_free)
	UI.primary_button(buttons, "Save image", func():
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null:
			on_error.call(TranslationServer.translate("Could not make the image."))
			return
		ActivityExport.deliver_bytes(image.save_png_to_buffer(), ActivityExport.file_name(int(ride.start),
			Time.get_time_zone_from_system().bias, "png"), "image/png", "*.png ; PNG image", parent, on_error))
