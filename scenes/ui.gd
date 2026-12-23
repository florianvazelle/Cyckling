class_name UI
## The app's design system: colour tokens, the shared Theme, and small builders used by every screen.

const C := {
	"bg": Color("0e1729"), "panel": Color("15233d"), "raised": Color("1e3253"), "border": Color("2a4170"),
	"text": Color("f4f6fb"), "muted": Color("98a6c0"), "accent": Color("f6c619"), "on_accent": Color("0e1729"),
	"ok": Color("5fd38d"), "warn": Color("f59e2c"), "error": Color("ef5b4c"),
	"brand": Color("5fbf45"), "brand_dark": Color("3d8f2c"), "shadow": Color("050a14", 0.6),
}
## The colours a rider can pick for their tile; profiles store the index.
const RIDER_COLOURS := [Color("ffe02a"), Color("469c3d"), Color("3390db"), Color("e68a2e"), Color("de4a3d"), Color("a57fe0")]
## Display face: titles, buttons, section headings and numbers. Text face: everything else.
const DISPLAY_FONT := "res://assets/fonts/BarlowCondensed-ExtraBold.ttf"
const TEXT_FONT := "res://assets/fonts/Barlow-Regular.ttf"
const TEXT_BOLD_FONT := "res://assets/fonts/Barlow-SemiBold.ttf"
## Label variations drawn in the display face; titles and sections are also upper case (see label()).
const DISPLAY_LABELS := ["TitleLabel", "SectionLabel", "MetricLabel", "FocalLabel", "HudLineLabel"]
const RADIUS := 6
## Animation durations: hover and press feedback, state changes and exits, screen and modal entrances.
const FAST := 0.12
const BASE := 0.2
const SLOW := 0.32
## Transparent: no outline.
const NONE := Color(0, 0, 0, 0)
## The slant of primary buttons and title bands.
const SLANT := -0.08
const MIN_TOUCH := 44
## Logical sizes below these use the compact layouts.
const COMPACT_WIDTH := 900
const COMPACT_HEIGHT := 560
## Menu screens keep their content in a centred column at most this wide.
const COLUMN_WIDTH := 960.0
## Screens laid out in columns() take this much instead.
const WIDE_WIDTH := 1120.0
## Content scale used when the real window is small, so controls stay tappable (see design.md).
const SMALL_WINDOW_SCALE := 1.35

static var _theme: Theme
static var _fonts := {}
static var _watching_resize := false
static var _cover: ColorRect
static var _loading: Control  # route name, stage and progress, shown on the cover while the ride world builds
static var _loading_title: Label
static var _loading_stage: Label
static var _loading_bar: ProgressBar
static var _going := false


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font(TEXT_FONT)
	t.default_font_size = 16
	t.set_stylebox("panel", "PanelContainer", box(C.panel))  # flat: a drop band under every card read as a stray margin
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", box(Color(C.panel, 0.82), NONE, 8))
	t.set_type_variation("BannerPanel", "PanelContainer")
	t.set_stylebox("panel", "BannerPanel", box(Color(C.ok, 0.16)))
	t.set_type_variation("HudInset", "PanelContainer")  # a darker box inside a HUD card
	t.set_stylebox("panel", "HudInset", box(Color(C.bg, 0.75)))
	_buttons(t, "Button", C.raised, C.text)
	t.set_type_variation("PrimaryButton", "Button")
	_buttons(t, "PrimaryButton", C.accent, C.on_accent, SLANT)
	t.set_type_variation("DangerButton", "Button")
	_buttons(t, "DangerButton", C.error, C.text, SLANT)
	t.set_type_variation("HudButton", "Button")  # tighter, for the ride HUD's row of icon and text buttons
	_buttons(t, "HudButton", C.raised, C.text)
	t.set_type_variation("StopButton", "HudButton")  # its red text warns, such as the ride's Finish
	_buttons(t, "StopButton", C.raised, C.error)
	for type in ["HudButton", "StopButton"]:
		t.set_constant("icon_max_width", type, 18)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var s: StyleBoxFlat = t.get_stylebox(state, type)
			s.content_margin_left = 10
			s.content_margin_right = 10
	t.set_type_variation("BandTab", "Button")  # text tabs in a title band, see band_tabs()
	for state in ["normal", "hover", "disabled"]:
		var plain := StyleBoxEmpty.new()
		plain.content_margin_left = 8
		plain.content_margin_right = 8
		t.set_stylebox(state, "BandTab", plain)
	for state in ["pressed", "hover_pressed"]:
		var underline := box(Color(0, 0, 0, 0), C.text, 0, 6)
		underline.content_margin_left = 8
		underline.content_margin_right = 8
		underline.set_border_width_all(0)
		underline.border_width_bottom = 3
		t.set_stylebox(state, "BandTab", underline)
	t.set_stylebox("focus", "BandTab", _outline(3))
	t.set_font_size("font_size", "BandTab", 24)
	for state in ["font_color", "font_disabled_color"]:
		t.set_color(state, "BandTab", Color(C.text, 0.65))
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(state, "BandTab", C.text)
	t.set_type_variation("Chip", "Button")
	_buttons(t, "Chip", C.raised, C.muted)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var fill: Color = {"normal": C.raised, "hover": C.raised, "pressed": C.brand,
			"hover_pressed": C.brand, "disabled": Color(C.raised, 0.4)}[state]
		t.set_stylebox(state, "Chip", box(fill, NONE, 18))
	for state in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		t.set_color(state, "Chip", C.on_accent)
	t.set_color("font_hover_color", "Chip", C.text)
	t.set_type_variation("Avatar", "Button")
	_buttons(t, "Avatar", C.brand, C.on_accent)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s: StyleBoxFlat = t.get_stylebox(state, "Avatar")
		s.set_corner_radius_all(MIN_TOUCH / 2 + (3 if state == "focus" else 0))  # the ring sits 3 px outside
		s.set_content_margin_all(0)  # the minimum size alone makes it a circle
		s.anti_aliasing = true
	t.set_type_variation("RiderTile", "Button")  # its fill is the rider's colour, see paint_tile()
	t.set_font("font", "RiderTile", font(DISPLAY_FONT))
	t.set_font_size("font_size", "RiderTile", 72)
	var tile_ring := _outline(14)
	tile_ring.border_color = C.text
	tile_ring.set_border_width_all(4)
	tile_ring.set_expand_margin_all(8)
	t.set_stylebox("focus", "RiderTile", tile_ring)
	t.set_type_variation("MainMenuButton", "Button")
	_buttons(t, "MainMenuButton", C.brand_dark, C.text, SLANT)
	t.set_type_variation("MenuPrimary", "Button")
	_buttons(t, "MenuPrimary", C.accent, C.on_accent, SLANT)
	for type in ["MainMenuButton", "MenuPrimary"]:
		t.set_font_size("font_size", type, 28)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())  # focus shows as the lift, see menu_button()
	t.set_type_variation("ListRow", "Button")
	_buttons(t, "ListRow", Color(C.raised, 0.7), C.text)
	t.set_font("font", "ListRow", font(TEXT_BOLD_FONT))
	t.set_font_size("font_size", "ListRow", 17)
	t.set_type_variation("SelectedRow", "ListRow")
	_buttons(t, "SelectedRow", C.brand, C.on_accent)
	for type in ["ListRow", "SelectedRow", "Chip"]:  # these sit in scrolled lists, which would clip an outer ring
		var ring := _outline(18 if type == "Chip" else 3)
		ring.set_expand_margin_all(0)
		ring.border_color = C.brand if type == "ListRow" else C.text
		t.set_stylebox("focus", type, ring)
	_buttons(t, "OptionButton", C.raised, C.text)
	_buttons(t, "CheckButton", Color(C.raised, 0.0), C.text)
	t.set_stylebox("hover", "CheckButton", box(Color(C.raised, 0.6)))
	t.set_stylebox("hover_pressed", "CheckButton", box(Color(C.raised, 0.6)))  # a switch that is on hovers like one that is off
	t.set_icon("checked", "CheckButton", load("res://assets/ui/switch-on.svg"))
	t.set_icon("unchecked", "CheckButton", load("res://assets/ui/switch-off.svg"))
	t.set_icon("checked_disabled", "CheckButton", load("res://assets/ui/switch-on.svg"))
	t.set_icon("unchecked_disabled", "CheckButton", load("res://assets/ui/switch-off.svg"))
	for type in ["LineEdit"]:
		t.set_stylebox("normal", type, box(C.bg))
		t.set_stylebox("focus", type, _outline())
		t.set_color("font_color", type, C.text)
		t.set_color("font_placeholder_color", type, C.muted)
		t.set_color("caret_color", type, C.brand)
		t.set_color("selection_color", type, Color(C.brand, 0.35))
	t.set_color("font_color", "Label", C.text)
	for v in [["MutedLabel", C.muted, 13], ["TitleLabel", C.text, 40], ["SectionLabel", C.text, 22],
			["MetricLabel", C.text, 32], ["FocalLabel", C.text, 64], ["HudLineLabel", C.text, 20], ["OkLabel", C.ok, 16],
			["WarnLabel", C.warn, 16], ["ErrorLabel", C.error, 16], ["SmallLabel", C.text, 13]]:
		t.set_type_variation(v[0], "Label")
		t.set_color("font_color", v[0], v[1])
		t.set_font_size("font_size", v[0], v[2])
		if v[0] in DISPLAY_LABELS:
			t.set_font("font", v[0], font(DISPLAY_FONT))
	t.set_font("font", "MutedLabel", font(TEXT_BOLD_FONT))
	t.set_font("font", "SmallLabel", font(TEXT_BOLD_FONT))  # MutedLabel's size and weight in the text colour
	for type in ["Button", "OptionButton", "CheckButton"]:
		t.set_font("font", type, font(DISPLAY_FONT))
		t.set_font_size("font_size", type, 19)
	t.set_stylebox("slider", "HSlider", box(C.border, NONE, 3, 3))
	t.set_stylebox("grabber_area", "HSlider", box(C.brand, NONE, 3, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(C.brand.lightened(0.1), NONE, 3, 3))
	t.set_icon("grabber", "HSlider", load("res://assets/ui/grabber.svg"))
	t.set_icon("grabber_highlight", "HSlider", load("res://assets/ui/grabber.svg"))
	for window in ["AcceptDialog", "ConfirmationDialog", "PopupMenu", "FileDialog"]:
		t.set_stylebox("panel", window, box(C.panel, NONE, RADIUS, 11, 0.0, true))
	for state in ["title_panel", "title_collapsed_panel"]:
		t.set_stylebox(state, "FoldableContainer", box(Color(C.raised, 0.7), NONE, RADIUS, 9))
	for state in ["title_hover_panel", "title_collapsed_hover_panel"]:
		t.set_stylebox(state, "FoldableContainer", box(C.raised, NONE, RADIUS, 9))
	t.set_stylebox("panel", "FoldableContainer", box(Color(C.panel, 0.9)))
	t.set_font("font", "FoldableContainer", font(TEXT_BOLD_FONT))
	t.set_color("font_color", "FoldableContainer", C.text)
	t.set_color("hover_font_color", "FoldableContainer", C.text)
	t.set_stylebox("embedded_border", "Window", box(C.panel))
	t.set_color("title_color", "Window", C.text)
	t.set_color("font_color", "PopupMenu", C.text)
	t.set_color("font_hover_color", "PopupMenu", C.text)
	t.set_stylebox("hover", "PopupMenu", box(C.brand_dark, NONE, 3, 4))
	var track := box(Color(C.raised, 0.5), NONE, 3, 0)
	track.content_margin_left = 3  # a slim 6 px bar
	track.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := box(C.brand if state != "grabber" else C.border, NONE, 3, 0)
		thumb.content_margin_left = 3
		thumb.content_margin_right = 3
		t.set_stylebox(state, "VScrollBar", thumb)
	_theme = t
	return t


## A bundled font with tabular figures, so numbers keep their width as they change.
static func font(path: String) -> FontVariation:
	if _fonts.has(path):
		return _fonts[path]
	var f := FontVariation.new()
	_fonts[path] = f
	f.base_font = load(path)
	f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	return f


## A flat style without an outline unless border is given. margin_y keeps controls at least MIN_TOUCH tall.
## skew slants it (primary buttons, title bands); shadow adds the hard drop shadow panels use for depth.
static func box(fill: Color, border := NONE, radius := RADIUS, margin_y := 11, skew := 0.0, shadow := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.skew = Vector2(skew, 0)
	var slant_room := absf(skew) * (MIN_TOUCH + 4)  # the slanted edge must not cut into the text
	s.content_margin_left = 14 + slant_room
	s.content_margin_right = 14 + slant_room
	s.content_margin_top = margin_y
	s.content_margin_bottom = margin_y
	if shadow:
		s.shadow_color = C.shadow
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, 4)
	s.anti_aliasing = skew != 0.0
	return s


## The focus ring, the only outline in the app.
static func _outline(radius := RADIUS, skew := 0.0) -> StyleBoxFlat:
	var s := box(Color(0, 0, 0, 0), C.brand, radius, 11, skew)
	s.draw_center = false
	s.set_border_width_all(3)
	s.set_expand_margin_all(3)
	return s


static func _buttons(t: Theme, type: String, fill: Color, ink: Color, skew := 0.0) -> void:
	var radius := 3 if type != "Chip" else 18
	t.set_stylebox("normal", type, box(fill, NONE, radius, 11, skew))
	t.set_stylebox("hover", type, box(fill, NONE, radius, 11, skew))  # the hover glow is a tween, see _feedback()
	t.set_stylebox("pressed", type, box(fill.darkened(0.15), NONE, radius, 11, skew))
	t.set_stylebox("hover_pressed", type, box(fill.darkened(0.15), NONE, radius, 11, skew))  # else Godot's default, smaller margins
	t.set_stylebox("disabled", type, box(Color(fill, 0.35), NONE, radius, 11, skew))
	t.set_stylebox("focus", type, _outline(radius, skew))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(state, type, ink)
		t.set_color(state.replace("font", "icon"), type, ink)  # white SVG icons take the text colour
	t.set_color("font_disabled_color", type, Color(ink, 0.45))


## A tween owned by node (it dies with it), easing out. Call set_ease(Tween.EASE_IN) on it for exits.
static func tween(node: Node) -> Tween:
	return node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## False when the rider turned on "Reduce motion": no slides, scales or tilts, elements appear in their final state.
## node finds the Profile autoload from its own top ancestor, which also works before it enters the tree.
static func motion_ok(node: Node = null) -> bool:
	var top: Node = node
	while top and top.get_parent():
		top = top.get_parent()
	if top == null:
		var tree := Engine.get_main_loop() as SceneTree
		top = tree.root if tree else null
	var profile: Node = top.get_node_or_null("Profile") if top else null
	return profile == null or not profile.data.reduce_motion


## Shows or hides node with a fade instead of popping. Safe to call every frame with the same value.
static func fade_visible(node: CanvasItem, on: bool) -> void:
	if node.get_meta("fade_to", node.visible) == on and (on or not node.visible or node.has_meta("fade")):
		return
	node.set_meta("fade_to", on)
	if node.has_meta("fade"):
		node.get_meta("fade").kill()
		node.remove_meta("fade")
	if not node.is_inside_tree() or not motion_ok(node):
		node.visible = on
		node.modulate.a = 1.0
		return
	if on and not node.visible:
		node.modulate.a = 0.0
		node.visible = true
	var fade := tween(node)
	if not on:
		fade.set_ease(Tween.EASE_IN)
	fade.tween_property(node, "modulate:a", 1.0 if on else 0.0, BASE)
	fade.tween_callback(func():
		node.remove_meta("fade")
		if not on:
			node.visible = false
			node.modulate.a = 1.0)
	node.set_meta("fade", fade)


## Applies the theme app-wide (dialogs included) and keeps the compact scale in step with the window.
static func apply_to(tree: SceneTree) -> void:
	tree.root.theme = theme()
	if not _watching_resize:
		_watching_resize = true
		tree.root.size_changed.connect(_fit_window.bind(tree.root))
	_fit_window(tree.root)


static func _fit_window(root: Window) -> void:
	var small := root.size.x < COMPACT_WIDTH or root.size.y < COMPACT_HEIGHT
	root.content_scale_factor = SMALL_WINDOW_SCALE if small else 1.0


static func is_compact(logical_size: Vector2) -> bool:
	return logical_size.x < COMPACT_WIDTH or logical_size.y < COMPACT_HEIGHT


## A menu screen: the home picture dimmed behind, then a centred column (at most COLUMN_WIDTH wide) holding the
## title band, the screen's content and its footer, which is returned. Put content that can grow in scroll().
## background is false for screens drawn over the 3D world.
static func screen(parent: Control, title: String, background := true, width := COLUMN_WIDTH) -> VBoxContainer:
	if parent.is_inside_tree():
		apply_to(parent.get_tree())
	parent.theme = theme()  # theme inheritance stops at CanvasLayers, so set it on the screen too
	parent.set_meta("menu_screen", true)  # its buttons take keyboard focus, see _menu_focus()
	_focus_first.call_deferred(parent)
	parent.add_child(FocusReveal.new())
	if background:
		var bg := ColorRect.new()
		bg.color = C.bg
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(bg)
		var picture := TextureRect.new()
		picture.texture = load("res://assets/ui/home_bg.jpg")
		picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.modulate = Color(1, 1, 1, 0.12)  # a hint of the world behind the menus, never competing with them
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(picture)
	var page := VBoxContainer.new()
	page.anchor_left = 0.5
	page.anchor_right = 0.5
	page.anchor_bottom = 1.0
	page.offset_top = 24
	page.offset_bottom = -24
	page.add_theme_constant_override("separation", 12)
	parent.add_child(page)
	page.set_meta("max_width", width)
	_fit_column(page)
	parent.resized.connect(_fit_column.bind(page))
	if title:
		title_band(page, title)
	_enter.call_deferred(page)  # once the screen has built its content
	return page


## Menu screens are driven with the arrow keys, Enter and Esc, so buttons built inside one take focus.
## The ride screen is no menu: there the arrow keys drive the trainer and buttons never take focus.
static func _menu_focus(node: Control) -> void:
	var up := node.get_parent()
	var areas := []
	while up:
		if up is ScrollContainer:
			areas.append(up)
		if up.has_meta("menu_screen"):
			node.focus_mode = Control.FOCUS_ALL
			for area in areas:
				area.follow_focus = true  # arrow keys scroll the list, so rows below the fold stay reachable
			return
		up = up.get_parent()


## A click or tap leaves focus on the control, hidden (gui/common/show_focus_state_on_pointer_event). Enter or
## Space then shows that focus instead of pressing the control again, as the arrow keys already do.
class FocusReveal extends Node:
	func _input(event: InputEvent) -> void:
		if not (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")):
			return
		var focused := get_viewport().gui_get_focus_owner()
		if focused and not focused.has_focus(true):
			get_viewport().set_input_as_handled()
			focused.release_focus()  # re-entering emits focus_entered, so the glow and lift follow
			focused.grab_focus()


## Focuses the screen's main action, else the first button in its scrolled content (a list's first row), else
## Back, so the keyboard works at once and a lone Delete is never the default.
static func _focus_first(screen: Control) -> void:
	if not is_instance_valid(screen) or DisplayServer.is_touchscreen_available():
		return  # no focus ring on touch screens
	var choices: Array = [screen.find_child("Main", true, false)]
	for area in screen.find_children("*", "ScrollContainer", true, false):
		choices.append_array(area.find_children("*", "BaseButton", true, false))
	choices.append(screen.find_child("Back", true, false))
	choices.append_array(screen.find_children("*", "BaseButton", true, false))
	for b in choices:
		if b is BaseButton and b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL:
			b.grab_focus()
			return


## Keeps the column centred, at most its max_width (COLUMN_WIDTH unless the screen asked for more), with 24 px (16 px compact) gutters.
static func _fit_column(page: Control) -> void:
	var width: float = page.get_parent().size.x
	var compact := is_compact(page.get_parent().size)
	var gutter := 16.0 if compact else 24.0
	page.offset_top = 12.0 if compact else 24.0
	page.offset_bottom = -page.offset_top
	page.add_theme_constant_override("separation", 8 if compact else 12)
	var half := minf(page.get_meta("max_width", COLUMN_WIDTH), width - 2.0 * gutter) / 2.0
	page.offset_left = -half
	page.offset_right = half


## The scrolling body of a screen: fills the space between the title band and the footer. Returns its rows box.
static func scroll(page: Control, separation := 10) -> VBoxContainer:
	var area := ScrollContainer.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(area)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", separation)
	area.add_child(rows)
	return rows


## The green slanted band at the top of a screen with its title. Returns the band's row, where a screen can put
## chips or a button on the right.
static func title_band(page: Control, title: String) -> HBoxContainer:
	var band := TitleBand.new()
	var style := box(C.brand, NONE, 2, 6, SLANT)
	style.content_margin_left = 22
	style.content_margin_right = 14
	band.add_theme_stylebox_override("panel", style)
	page.add_child(band)
	var line := row(band, 12)
	var heading := label(line, title, "TitleLabel")
	if page.is_inside_tree() and is_compact(page.get_viewport_rect().size):
		heading.add_theme_font_size_override("font_size", 28)  # small windows: a slimmer band
	heading.add_theme_color_override("font_shadow_color", Color(C.brand_dark.darkened(0.3), 0.9))
	heading.add_theme_constant_override("shadow_offset_x", 0)
	heading.add_theme_constant_override("shadow_offset_y", 3)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.clip_text = true
	return line


## The band's darker diagonal on its right third, as on the Options screen of the references.
class TitleBand extends PanelContainer:
	func _draw() -> void:
		var h := size.y
		var x := size.x * 0.66
		var lean := h * absf(SLANT)  # follows the band's own slant
		draw_colored_polygon(PackedVector2Array([Vector2(x + h * 0.6 + lean, 0), Vector2(size.x + lean, 0),
			Vector2(size.x - lean, h), Vector2(x - lean, h)]), C.brand_dark)


## The bottom of a screen: Back with its Esc key on the left, key hints in the middle, the main action (yellow)
## on the right when main_text is given. Esc anywhere on the screen does back too. Returns the row.
static func footer(page: Control, back: Callable, main_text := "", main := Callable()) -> HBoxContainer:
	var bar := row(page, 12)
	keycap(bar, "Esc")
	var back_button := button(bar, "Back", back)
	back_button.name = "Back"
	var hint := row(bar, 6)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	# hidden in small windows, where Back and the main action need the whole width
	hint.visible = not DisplayServer.is_touchscreen_available() and not (page.is_inside_tree() and is_compact(page.get_viewport().get_visible_rect().size))
	for pair in [["Arrows", "Move"], ["Enter", "Select"]]:
		keycap(hint, pair[0])
		label(hint, pair[1], "MutedLabel").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if main_text:
		primary_button(bar, main_text, main).name = "Main"
	var esc := EscCatcher.new()
	esc.on_cancel = back
	bar.add_child(esc)
	return bar


## A key such as "Esc", "PageUp" or "?": its Kenney prompt from assets/ui/keys (CC0), else a small light text cap.
static func keycap(parent: Control, key: String) -> Control:
	var path := "res://assets/ui/keys/%s.png" % {"?": "question"}.get(key, key.to_lower())
	var cap: Control
	if ResourceLoader.exists(path):
		var icon := TextureRect.new()
		icon.texture = load(path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)  # the 64 px prompts have a margin; the key itself is ~22 px
		icon.tooltip_text = key
		parent.add_child(icon)
		cap = icon
	else:
		var text := label(parent, key, "MutedLabel")
		var style := box(C.text, NONE, 6, 2)
		style.content_margin_left = 7
		style.content_margin_right = 7
		text.add_theme_stylebox_override("normal", style)
		text.add_theme_color_override("font_color", C.bg)
		cap = text
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.visible = not DisplayServer.is_touchscreen_available()
	return cap


## Calls on_cancel when Esc (ui_cancel) reaches it. Nodes added later get the key first, so an open modal's
## catcher closes the modal and the screen's Back doesn't also fire.
class EscCatcher extends Node:
	var on_cancel: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel") and on_cancel.is_valid():
			get_viewport().set_input_as_handled()
			on_cancel.call()


## The screen's entrance: the page slides up 16 px while its parts fade in one after another (rows in a scrolled
## list count as parts). Only alpha is staggered, because containers own their children's positions.
## Faded parts still take clicks, so the screen is usable at once.
static func _enter(page: Control) -> void:
	if not is_instance_valid(page) or not motion_ok(page):
		return
	var items: Array[CanvasItem] = []
	for child in page.get_children():
		var list := _scrolled_list(child)
		if list:
			for row in list.get_children().slice(0, 12):  # rows further down are off screen anyway
				items.append(row)
		elif child is CanvasItem:
			items.append(child)
	var step := minf(0.03, (0.25 - FAST) / maxf(items.size(), 1.0))  # the whole stagger ends within 0.25 s
	for i in items.size():
		items[i].modulate.a = 0.0
		tween(items[i]).tween_property(items[i], "modulate:a", 1.0, FAST).set_delay(i * step)
	var slide := tween(page)
	slide.tween_property(page, "position:y", page.position.y, SLOW).from(page.position.y + 16.0)


## The box of rows inside a ScrollContainer (also one wrapped in a margin or centring container), else null.
static func _scrolled_list(node: Node) -> Container:
	if not node is ScrollContainer or node.get_child_count() == 0:
		return null
	var inner := node.get_child(0)
	while inner is Container and inner.get_child_count() == 1 and not inner is BoxContainer:
		inner = inner.get_child(0)
	return inner if inner is Container else null


static func label(parent: Control, text: String, variation := "") -> Label:
	var node := Label.new()
	node.text = text
	node.theme_type_variation = variation
	node.uppercase = variation in ["TitleLabel", "SectionLabel"]
	parent.add_child(node)
	return node


## Secondary button. Its text is translated once and set in upper case (see caps()); icon_name goes before it.
static func button(parent: Control, text: String, pressed: Callable, icon_name := "") -> Button:
	var node := Button.new()
	caps(node, text)
	if icon_name:
		set_icon(node, icon_name)
	node.custom_minimum_size = Vector2(MIN_TOUCH * 2, MIN_TOUCH)
	node.focus_mode = Control.FOCUS_NONE  # arrow keys drive the simulated trainer
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # keeps its height in a row next to taller content
	node.pressed.connect(pressed)
	_feedback(node)
	parent.add_child(node)
	_menu_focus(node)
	return node


## Hover and focus brighten node over FAST instead of snapping; pressing still swaps its style in the same frame.
static func _feedback(node: BaseButton, glow := Color(1.15, 1.15, 1.15)) -> void:
	var light := func(on: bool) -> void:
		if node.has_meta("glow"):
			node.get_meta("glow").kill()
		var target := glow if on and not node.disabled else Color.WHITE
		if not motion_ok(node):
			node.self_modulate = target
			return
		var t := tween(node)
		t.tween_property(node, "self_modulate", target, FAST)
		node.set_meta("glow", t)
	node.mouse_entered.connect(light.bind(true))
	node.mouse_exited.connect(light.bind(false))
	node.focus_entered.connect(func(): light.call(node.has_focus(true)))  # not after a click, see FocusReveal
	node.focus_exited.connect(light.bind(false))


## Sets a button's text translated and in upper case. Button has no uppercase switch, so the text is fixed
## here and auto-translation is off: change it with caps() again, and screens open after a language change rebuild.
static func caps(node: Button, text: String) -> void:
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.text = TranslationServer.translate(text).to_upper()


## One of the white SVG icons in assets/ui/icons, tinted (default: the text colour).
static func icon(parent: Control, icon_name: String, tint: Color = C.text, size := 24) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load("res://assets/ui/icons/%s.svg" % icon_name)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = Vector2(size, size)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.modulate = tint
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


## Puts one of the white SVG icons in assets/ui/icons on a button; it takes the text colour.
static func set_icon(node: Button, icon_name: String) -> void:
	node.icon = load("res://assets/ui/icons/%s.svg" % icon_name)


## A square button showing only an icon; tip names it on hover.
static func icon_button(parent: Control, icon_name: String, tip: String, pressed: Callable) -> Button:
	var node := square_button(parent, "", pressed)
	set_icon(node, icon_name)
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.tooltip_text = TranslationServer.translate(tip)  # caps() turned auto-translation off
	return node


## A square secondary button for − / + style controls.
static func square_button(parent: Control, text: String, pressed: Callable) -> Button:
	var node := button(parent, text, pressed)
	node.custom_minimum_size.x = MIN_TOUCH
	return node


## The screen's main action; use once per screen.
static func primary_button(parent: Control, text: String, pressed: Callable) -> Button:
	var node := button(parent, text, pressed)
	node.theme_type_variation = "PrimaryButton"
	return node


## A big main menu button: green (yellow for the main action), slanted. Hovered or focused, it brightens, grows
## and tilts, like the selected entry of the reference menus. count shows on its right, such as "22".
static func menu_button(parent: Control, text: String, pressed: Callable, primary := false, count := "") -> Button:
	var node := button(parent, text, pressed)
	node.theme_type_variation = "MenuPrimary" if primary else "MainMenuButton"
	node.custom_minimum_size = Vector2(0, 58)
	node.size_flags_vertical = Control.SIZE_FILL
	node.add_theme_color_override("font_shadow_color", Color(C.shadow, 0.5))
	node.add_theme_constant_override("shadow_offset_y", 2)
	if count:
		var badge := label(node, count, "MutedLabel")
		badge.add_theme_color_override("font_color", Color(C.on_accent if primary else C.text, 0.75))
		badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lift := func() -> void:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
		var on := node.has_focus(true) or node.get_global_rect().has_point(node.get_global_mouse_position())
		node.pivot_offset = node.size / 2.0
		if node.has_meta("lift"):
			node.get_meta("lift").kill()
		var scale_to := Vector2(1.06, 1.06) if on else Vector2.ONE
		var turn := deg_to_rad(-1.5) if on else 0.0
		if not motion_ok(node):
			node.scale = Vector2.ONE  # reduce motion: the glow alone marks it
			node.rotation = 0.0
			return
		var t := tween(node).set_trans(Tween.TRANS_BACK)  # a small overshoot gives it bounce
		t.tween_property(node, "scale", scale_to, BASE)
		t.parallel().tween_property(node, "rotation", turn, BASE)
		node.set_meta("lift", t)
	for event in ["mouse_entered", "mouse_exited", "focus_entered", "focus_exited"]:
		node.connect(event, func(): lift.call_deferred())
	node.focus_entered.connect(func(): node.z_index = 1)  # drawn over its neighbours while it grows
	node.focus_exited.connect(func(): node.z_index = 0)
	return node


## A full-width list row: its name on the left, detail (muted) on the right. selected paints it brand green,
## as the highlighted row of an options list. Names are shown as given, not in upper case.
static func list_row(parent: Control, text: String, detail: String, pressed: Callable, selected := false, icon_name := "") -> Button:
	var node := Button.new()
	node.theme_type_variation = "SelectedRow" if selected else "ListRow"
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.custom_minimum_size.y = MIN_TOUCH + 8
	node.focus_mode = Control.FOCUS_NONE
	node.pressed.connect(pressed)
	_feedback(node)
	parent.add_child(node)
	_menu_focus(node)
	var line := row(node, 12)  # labels rather than the button's own text, so a long name stops short of the detail
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	line.offset_left = 16
	line.offset_right = -16
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink: Color = C.on_accent if selected else C.text
	if icon_name:
		icon(line, icon_name, C.muted, 20)
	var name_label := label(line, text)
	name_label.add_theme_font_override("font", font(TEXT_BOLD_FONT))
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", ink)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	var info := label(line, detail, "MutedLabel")
	info.add_theme_color_override("font_color", Color(ink, 0.7) if selected else C.muted)
	info.visible = detail != ""
	for part in [name_label, info]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## One setting as a full-width row, label on the left and its control on the right, as in an options list.
## Returns the right-hand box: add the control there.
static func setting_row(parent: Control, text: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(Color(C.raised, 0.75), NONE, 3, 4))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var line := row(panel, 12)
	var name_label := label(line, text)
	name_label.add_theme_font_override("font", font(TEXT_BOLD_FONT))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var holder := row(line, 8)
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.custom_minimum_size.x = 200 if panel.is_inside_tree() and is_compact(panel.get_viewport_rect().size) else 300
	return holder


## Side-by-side cards of equal share, stacked in small windows. parent must be in the tree. Returns their boxes.
static func columns(parent: Control, count: int) -> Array[VBoxContainer]:
	var holder := BoxContainer.new()  # not an HBoxContainer: its orientation switches
	holder.add_theme_constant_override("separation", 20)
	parent.add_child(holder)
	var boxes: Array[VBoxContainer] = []
	for i in count:
		var inner := card(holder)
		inner.add_theme_constant_override("separation", 10)
		inner.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boxes.append(inner)
	var fit := func(): holder.vertical = is_compact(holder.get_viewport().get_visible_rect().size)
	fit.call()
	var viewport := holder.get_viewport()
	viewport.size_changed.connect(fit)
	holder.tree_exiting.connect(func(): viewport.size_changed.disconnect(fit))
	return boxes


## A text field with its caption above and an optional unit inside it, on the right (the unit label is the
## field's first child). parent must be in the tree.
static func field(parent: Control, caption: String, placeholder: String, unit := "") -> LineEdit:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	parent.add_child(column)
	label(column, caption, "MutedLabel")
	var input := LineEdit.new()
	input.placeholder_text = placeholder
	input.custom_minimum_size = Vector2(80, MIN_TOUCH)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(input)
	if unit:
		var suffix := label(input, unit, "MutedLabel")
		suffix.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		suffix.offset_left = -48
		suffix.offset_right = -12
		suffix.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		suffix.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		suffix.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var room: StyleBoxFlat = input.get_theme_stylebox("normal").duplicate()
		room.content_margin_right += 40  # typing stops short of the unit
		input.add_theme_stylebox_override("normal", room)
	return input


## A segmented choice: options as [value, text] pairs in a dark track, the chosen one lit. on_pick gets the value.
## Returns the track's row; select_segment() moves the light from code.
static func segments(parent: Control, options: Array, current: Variant, on_pick: Callable) -> HBoxContainer:
	var track := PanelContainer.new()
	var style := box(Color(C.bg, 0.8), NONE, 22, 4)
	style.content_margin_left = 4
	style.content_margin_right = 4
	track.add_theme_stylebox_override("panel", style)
	parent.add_child(track)
	var line := row(track, 4)
	for option in options:
		var node := chip(line, option[1], option[0] == current, func(_on):
			select_segment(line, option[0])  # pressing the lit one again keeps it lit
			on_pick.call(option[0]))
		node.set_meta("value", option[0])
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


## Text tabs for a title band: options as [value, text] pairs, upper case, the chosen one white and underlined.
## on_pick gets the value. Returns their row; select_segment() moves the underline from code.
static func band_tabs(band: HBoxContainer, options: Array, current: Variant, on_pick: Callable) -> HBoxContainer:
	var line := row(band, 4)
	for option in options:
		var node := Button.new()
		node.toggle_mode = true
		node.theme_type_variation = "BandTab"
		caps(node, option[1])
		node.button_pressed = option[0] == current
		node.set_meta("value", option[0])
		node.custom_minimum_size.y = MIN_TOUCH
		node.focus_mode = Control.FOCUS_NONE
		node.size_flags_vertical = Control.SIZE_SHRINK_END
		node.pressed.connect(func():
			select_segment(line, option[0])
			on_pick.call(option[0]))
		_feedback(node)
		line.add_child(node)
		_menu_focus(node)
	return line


static func select_segment(line: HBoxContainer, value: Variant) -> void:
	for node in line.get_children():
		node.set_pressed_no_signal(node.get_meta("value") == value)


## A setting that needs more than one line (a slider with its value, a hint under a switch), in the same raised box
## as setting_row(). Returns its box.
static func setting_block(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(Color(C.raised, 0.75), NONE, 3, 10))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	return inner


## A toggle chip for short filter lists; on_toggled receives the new state.
static func chip(parent: Control, text: String, on: bool, on_toggled: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.toggle_mode = true
	node.button_pressed = on
	node.theme_type_variation = "Chip"
	node.custom_minimum_size = Vector2(0, MIN_TOUCH)
	node.focus_mode = Control.FOCUS_NONE
	node.toggled.connect(on_toggled)
	_feedback(node)
	parent.add_child(node)
	_menu_focus(node)
	return node


## A rider's square tile: mark (their initial, or "+") on fill, with title and detail lines under it, both already
## translated where they are UI text. fill null makes the faint "add" tile. Returns the square button.
static func rider_tile(parent: Control, mark: String, fill: Variant, title: String, detail: String, pressed: Callable) -> Button:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	parent.add_child(column)
	var node := Button.new()
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.theme_type_variation = "RiderTile"
	node.custom_minimum_size = Vector2(132, 132)
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.focus_mode = Control.FOCUS_NONE
	paint_tile(node, mark, fill)
	node.pressed.connect(pressed)
	_feedback(node)
	column.add_child(node)
	_menu_focus(node)
	for line in [[title, ""], [detail, "MutedLabel"]]:
		if line[0]:
			var words := label(column, line[0], line[1])
			words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # rider names are never translated
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if line[1] == "":
				words.add_theme_font_override("font", font(TEXT_BOLD_FONT))
				words.add_theme_font_size_override("font_size", 20)
	return node


## Sets a rider tile's mark and fill (null: the faint "add" tile), for a preview that follows a form.
static func paint_tile(node: Button, mark: String, fill: Variant) -> void:
	node.text = mark
	var colour: Color = fill if fill != null else Color(C.raised, 0.45)
	for state in ["normal", "hover", "pressed", "disabled"]:
		node.add_theme_stylebox_override(state, box(colour.darkened(0.15) if state == "pressed" else colour,
			NONE if fill != null else C.border, 10))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		node.add_theme_color_override(state, ink_on(colour) if fill != null else C.muted)


## A round colour choice, ringed while chosen. Move the ring with set_pressed_no_signal.
static func swatch(parent: Control, colour: Color, on: bool, pressed: Callable) -> Button:
	var node := Button.new()
	node.toggle_mode = true
	node.button_pressed = on
	node.custom_minimum_size = Vector2(MIN_TOUCH, MIN_TOUCH)
	node.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		node.add_theme_stylebox_override(state, box(colour, C.text if state.ends_with("pressed") else NONE, MIN_TOUCH / 2))
	node.pressed.connect(pressed)
	_feedback(node)
	parent.add_child(node)
	_menu_focus(node)
	return node


## "anna berg van dijk" gives "AB": the first letters of the first two words. Rider data, never translated.
static func initials(rider_name: String) -> String:
	var words := Array(rider_name.split(" ", false).slice(0, 2))
	return "".join(words.map(func(w: String): return w[0])).to_upper()


## The round button with the rider's initials, on their colour when fill is given; hovering it shows the full name.
static func avatar(parent: Control, rider_name: String, pressed: Callable, fill: Variant = null) -> Button:
	var node := Button.new()
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.text = initials(rider_name)
	node.tooltip_text = rider_name
	node.theme_type_variation = "Avatar"
	if fill != null:
		for state in ["normal", "hover", "pressed"]:
			var round: StyleBoxFlat = theme().get_stylebox(state, "Avatar").duplicate()
			round.bg_color = fill.darkened(0.15) if state == "pressed" else fill
			node.add_theme_stylebox_override(state, round)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			node.add_theme_color_override(state, ink_on(fill))
	node.custom_minimum_size = Vector2(MIN_TOUCH, MIN_TOUCH)
	node.focus_mode = Control.FOCUS_NONE  # arrow keys drive the simulated trainer
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # a column would stretch it into a pill
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.pressed.connect(pressed)
	_feedback(node)
	parent.add_child(node)
	_menu_focus(node)
	return node


## kind: "ok", "warn", "error" or "muted".
static func status(parent: Control, text: String, kind := "muted") -> Label:
	return label(parent, text, {"ok": "OkLabel", "warn": "WarnLabel", "error": "ErrorLabel"}.get(kind, "MutedLabel"))


static func section(parent: Control, title: String) -> Label:
	return label(parent, title, "SectionLabel")


## A card: rounded panel holding a vertical box, which is returned. hud cards are translucent over 3D.
static func card(parent: Control, hud := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "HudPanel" if hud else ""
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # keep its own height in a row of cards
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	return inner


static func row(parent: Control, separation := 12) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


static func slider(parent: Control, value: float, step: float, on_changed: Callable) -> HSlider:
	var node := HSlider.new()
	node.custom_minimum_size = Vector2(240, MIN_TOUCH)
	node.step = step
	node.value = value
	node.value_changed.connect(on_changed)
	parent.add_child(node)
	return node


## A number with a small label above and a unit suffix. Call .set_value(text) on the result.
class Metric extends RefCounted:
	var value: Label
	var unit: Label
	var sub: Label
	var caption: Label

	func set_value(text: String) -> void:
		value.text = text


## icon (one of assets/ui/icons) sits before the caption, tinted.
static func metric(parent: Control, caption: String, unit: String, variation := "MetricLabel", icon_name := "",
		tint: Color = C.muted) -> Metric:
	var m := Metric.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -4)
	parent.add_child(column)
	var head: Control = column
	if icon_name:
		head = row(column, 5)
		icon(head, icon_name, tint, 16)
	m.caption = label(head, caption, "MutedLabel")
	m.caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line := row(column, 4)
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	m.value = label(line, "–", variation)
	m.unit = label(line, unit, "MutedLabel")
	m.unit.size_flags_vertical = Control.SIZE_SHRINK_END
	align_unit.call_deferred(m.value, m.unit)  # once the screen has its theme
	m.sub = label(column, "", "MutedLabel")
	m.sub.visible = false
	return m


## Dark or light text, whichever contrasts more with fill (WCAG ratio), for text on a coloured tile.
static func ink_on(fill: Color) -> Color:
	var l := func(c: Color) -> float: return c.srgb_to_linear().get_luminance() + 0.05
	return C.on_accent if l.call(fill) / l.call(C.on_accent) > l.call(C.text) / l.call(fill) else C.text


## Lifts unit so its baseline meets value's: a row aligns label bottoms, and a bigger font has a deeper descent.
## Call again after changing value's theme_type_variation.
static func align_unit(value: Label, unit: Label) -> void:
	if not is_instance_valid(value) or not is_instance_valid(unit):
		return  # the screen closed before the deferred call ran
	var lift := value.get_theme_font("font").get_descent(value.get_theme_font_size("font_size")) \
		- unit.get_theme_font("font").get_descent(unit.get_theme_font_size("font_size"))
	var box := StyleBoxEmpty.new()
	box.content_margin_bottom = maxf(lift, 0.0)
	unit.add_theme_stylebox_override("normal", box)


static func error_label(parent: Control) -> Label:
	var node := label(parent, "", "ErrorLabel")
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


## Asks before a destructive action: a modal with the question, Cancel (focused) and ok_text in red.
static func confirm(parent: Node, text: String, ok_text: String, on_ok: Callable) -> void:
	var m := modal(parent, ok_text, text)
	m.add_button("Cancel", "normal", Callable())
	m.add_button(ok_text, "danger", on_ok)


## A themed modal over a dim shade that blocks the screen: title band, body text, then buttons added with
## add_button(). Esc calls on_cancel (by default: just close). Pops in, and fades out on close().
static func modal(parent: Node, title: String, body_text := "") -> Modal:
	var m := Modal.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_STOP
	m.theme = theme()
	parent.add_child(m)
	m.trap_focus()
	var shade := ColorRect.new()
	shade.color = Color(C.bg, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(center)
	var card := PanelContainer.new()
	var style := box(C.panel, NONE, 4, 0, 0.0, true)
	style.content_margin_left = 0
	style.content_margin_right = 0
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	m.card = card
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	card.add_child(stack)
	title_band(stack, title).get_child(0).theme_type_variation = "SectionLabel"
	var inner := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 24)
	stack.add_child(inner)
	m.body = VBoxContainer.new()
	m.body.add_theme_constant_override("separation", 14)
	inner.add_child(m.body)
	if body_text:
		var words := label(m.body, body_text)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = 360
	m.buttons = row(m.body, 12)
	m.buttons.alignment = BoxContainer.ALIGNMENT_END
	var esc := EscCatcher.new()
	esc.on_cancel = func(): m.on_cancel.call() if m.on_cancel.is_valid() else m.close()
	m.add_child(esc)
	m.fit.call_deferred()
	m.pop_in(shade)
	return m


class Modal extends Control:
	var card: Control
	var body: VBoxContainer
	var buttons: HBoxContainer
	## Called by Esc instead of close() when set. Where closing without a choice means something, it lives here.
	var on_cancel: Callable
	var _focus: Button
	var _blocked: Array[Control] = []
	var _focus_before: Control  # gets the focus back on close

	## Keys must not reach the screen behind: a focused button there would also lift over the modal (z_index).
	func trap_focus() -> void:
		_focus_before = get_viewport().gui_get_focus_owner()
		var node: Node = self
		while node.get_parent():
			for other in node.get_parent().get_children():
				if other != node and other is Control and other.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED:
					other.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
					_blocked.append(other)
			node = node.get_parent()
		tree_exiting.connect(_release_focus_trap)

	func _release_focus_trap() -> void:
		for other in _blocked:
			if is_instance_valid(other):
				other.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if not _blocked.is_empty() and is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
			_focus_before.grab_focus.call_deferred()
		_blocked.clear()

	## kind: "primary" (yellow, focused), "danger" (red) or "normal". The button closes the modal, then calls
	## on_press if it is valid; with closes false, on_press closes it itself (once a form is accepted).
	func add_button(text: String, kind: String, on_press: Callable, closes := true) -> Button:
		var b := UI.button(buttons, text, func():
			if closes:
				close()
			if on_press.is_valid():
				on_press.call())
		b.theme_type_variation = {"primary": "PrimaryButton", "danger": "DangerButton"}.get(kind, "")
		b.focus_mode = Control.FOCUS_ALL
		if _focus == null or (kind == "primary" and _focus.theme_type_variation != "PrimaryButton"):
			_focus = b  # the main choice, else the first one: Cancel before a destructive action
		_focus.grab_focus.call_deferred()
		return b

	## Keeps the card inside small windows.
	func fit() -> void:
		var room := get_viewport_rect().size.x - 32.0
		card.custom_minimum_size.x = minf(520.0, room)
		for words in body.get_children():
			if words is Label:
				words.custom_minimum_size.x = minf(360.0, room - 48.0)

	func pop_in(shade: CanvasItem) -> void:
		modulate.a = 0.0
		var t := UI.tween(self)
		t.tween_property(self, "modulate:a", 1.0, UI.SLOW if UI.motion_ok(self) else UI.FAST)
		if UI.motion_ok(self):
			card.pivot_offset = Vector2.ZERO
			card.resized.connect(func(): card.pivot_offset = card.size / 2.0)
			card.scale = Vector2(0.96, 0.96)
			t.parallel().tween_property(card, "scale", Vector2.ONE, UI.SLOW)

	func close() -> void:
		if is_queued_for_deletion() or has_meta("closing"):
			return
		set_meta("closing", true)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_release_focus_trap()  # the screen takes keys again while this fades out
		var t := UI.tween(self).set_ease(Tween.EASE_IN)
		t.tween_property(self, "modulate:a", 0.0, UI.BASE if UI.motion_ok(self) else UI.FAST / 2.0)
		t.tween_callback(queue_free)


static func go(tree: SceneTree, scene: String) -> void:
	if _going:
		return
	_going = true
	var cover := _cover_for(tree)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.visible = true
	var ride := scene == "free_ride"
	_loading.visible = ride
	if ride:
		if not WorkoutLibrary.selected.is_empty():
			_loading_title.text = WorkoutLibrary.selected.name
		elif RouteLibrary.selected:
			_loading_title.text = RouteLibrary.selected.name
		else:
			_loading_title.text = _loading_title.tr("Free ride")
		_loading_stage.text = ""
		_loading_bar.value = 0.0
	var half := BASE if motion_ok() else FAST / 2.0
	var reveal := FAST if motion_ok() else FAST / 2.0
	var fade := tween(cover).set_ease(Tween.EASE_IN)
	fade.tween_property(cover, "modulate:a", 1.0, half)
	fade.tween_callback(func():
		if ride:
			await tree.process_frame  # draw the loading content before the scene change blocks
		var err := tree.change_scene_to_file("res://scenes/%s.tscn" % scene)
		if err != OK:
			push_error("Cannot open %s: %s" % [scene, error_string(err)])
			_uncover(cover, 0.0)
		else:
			tree.scene_changed.connect(func():
				var world := tree.current_scene
				if world and world.has_signal("loaded") and not world.is_loaded:  # the ride world builds over several frames
					world.load_progress.connect(_show_progress)
					world.loaded.connect(func(): _uncover(cover, reveal), CONNECT_ONE_SHOT)
				else:
					# a quick reveal, so the new screen's own entrance (see _enter) is what the rider sees arriving
					_uncover(cover, reveal), CONNECT_ONE_SHOT))


static func _show_progress(fraction: float, stage: String) -> void:
	_loading_stage.text = stage
	if motion_ok():
		tween(_loading_bar).tween_property(_loading_bar, "value", fraction, FAST)
	else:
		_loading_bar.value = fraction


static func _uncover(cover: ColorRect, duration: float) -> void:
	var fade := tween(cover)
	fade.tween_property(cover, "modulate:a", 0.0, duration)
	fade.tween_callback(func():
		cover.visible = false
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_loading.visible = false
		_going = false)


## The full-screen navy cover used by go(). It lives on the root, so it survives scene changes.
static func _cover_for(tree: SceneTree) -> ColorRect:
	if is_instance_valid(_cover):
		return _cover
	var layer := CanvasLayer.new()
	layer.layer = 128
	tree.root.add_child(layer)
	_cover = ColorRect.new()
	_cover.color = C.bg
	_cover.modulate.a = 0.0
	_cover.visible = false
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_cover)
	_loading = CenterContainer.new()
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.theme = theme()  # a CanvasLayer is out of the window theme's reach
	_loading.visible = false
	_cover.add_child(_loading)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_loading.add_child(column)
	_loading_title = label(column, "", "TitleLabel")
	_loading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_bar = ProgressBar.new()
	_loading_bar.max_value = 1.0
	_loading_bar.step = 0.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(320, 8)
	_loading_bar.add_theme_stylebox_override("background", box(C.raised, NONE, 4, 0))
	_loading_bar.add_theme_stylebox_override("fill", box(C.accent, NONE, 4, 0))
	column.add_child(_loading_bar)
	_loading_stage = label(column, "", "MutedLabel")
	_loading_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return _cover


## "–" for absent values, else the value formatted with pattern.
static func num(value: Variant, pattern := "%d") -> String:
	return "–" if value == null else pattern % (roundi(value) if pattern == "%d" else value)

