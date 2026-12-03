class_name WorkoutsScreen
extends Control
## Workout library: a filterable list next to a detail panel with stats, chart, parameters and blocks.

const LENGTHS := [["Any length", 0, INF], ["Up to 30 min", 0, 30], ["Up to 45 min", 0, 45], ["30-60 min", 30, 60],
	["60-90 min", 60, 90], ["Over 90 min", 90, INF]]
const MAX_TSS := [["Any TSS", INF], ["TSS up to 50", 50], ["TSS up to 75", 75], ["TSS up to 100", 100], ["TSS up to 150", 150]]

var _search: LineEdit
var _tab := "Library"
var _tab_chips: Array[Button] = []
var _goal := "All goals"
var _race := "Any race"
var _length := 0
var _goal_chips: Array[Button] = []
var _race_chips: Array[Button] = []
var _length_chips: Array[Button] = []
var _effort: OptionButton
var _tss: OptionButton
var _sort: OptionButton
var _count: Label
var _list: VBoxContainer
var _details: VBoxContainer
var _entry := {}
var _params := {}
var _stats: Array = []
var _graph: WorkoutGraph
var _blocks: VBoxContainer
var _message: Label
var _start: Button


func _ready() -> void:
	var compact := UI.is_compact(get_viewport().get_visible_rect().size)
	var box := UI.screen(self, "Workouts", true, 1200.0)  # a list beside a detail panel needs the room
	var band: HBoxContainer = box.get_child(0).get_child(0)
	var top := UI.row(band if compact else box)
	var subtitle := UI.label(top, tr("Targets at %d W FTP. Every number below follows your FTP.") % Profile.data.ftp_w, "MutedLabel")
	subtitle.size_flags_horizontal = SIZE_EXPAND_FILL
	subtitle.size_flags_vertical = SIZE_SHRINK_CENTER
	subtitle.visible = not compact
	UI.button(top, "Import workout", func(): FilePicker.open_bytes(self, WorkoutImport.EXTENSIONS, _preview))
	_message = UI.error_label(box)
	_message.visible = false
	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	box.add_child(split)
	# Filters and list scroll together, so small windows still show the list.
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(list_scroll)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	list_scroll.add_child(left)
	_build_filters(left, left if compact else band)  # the tabs sit in the title band when there is room
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	left.add_child(_list)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 290 if compact else 470
	split.add_child(panel)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 10)
	panel.add_child(_details)
	_start = UI.footer(box, UI.go.bind(get_tree(), "main_menu"), "Start workout", _ride).get_node("Main")
	_open_first()


## Opens the first workout of the current tab, or leaves the detail panel empty.
func _open_first() -> void:
	var first := WorkoutLibrary.sort(WorkoutLibrary.in_tab(WorkoutLibrary.entries(), _tab), "default")
	if first.is_empty():
		_entry = {}
		_start.disabled = true
		for child in _details.get_children():
			child.queue_free()
		_refresh_list()
	else:
		_open(first[0])


func _build_filters(parent: Control, tabs_parent: Control) -> void:
	var tab_row: Container = HFlowContainer.new() if tabs_parent == parent else HBoxContainer.new()  # a row in the band
	tabs_parent.add_child(tab_row)
	for i in WorkoutLibrary.TABS.size():
		_tab_chips.append(UI.chip(tab_row, WorkoutLibrary.TABS[i], WorkoutLibrary.TABS[i] == _tab, func(_on): _pick_tab(i)))
	_search = LineEdit.new()
	_search.placeholder_text = "Search by name or goal"
	_search.custom_minimum_size.y = UI.MIN_TOUCH
	_search.text_changed.connect(func(_t): _refresh_list())
	parent.add_child(_search)
	var goals := ["All goals"]
	for t in WorkoutLibrary.templates():
		if t.goal not in goals:
			goals.append(t.goal)
	var goal_row := HFlowContainer.new()
	parent.add_child(goal_row)
	for goal in goals:
		_goal_chips.append(UI.chip(goal_row, goal, goal == _goal, func(_on): _pick_goal(goal)))
	var race_row := HFlowContainer.new()
	parent.add_child(race_row)
	for race in ["Any race"] + WorkoutLibrary.RACES:
		_race_chips.append(UI.chip(race_row, race, race == _race, func(_on): _pick_race(race)))
	var length_row := HFlowContainer.new()
	parent.add_child(length_row)
	for i in LENGTHS.size():
		_length_chips.append(UI.chip(length_row, LENGTHS[i][0], i == _length, func(_on): _pick_length(i)))
	var more := HFlowContainer.new()  # wraps on narrow windows instead of widening the page
	parent.add_child(more)
	_effort = _options(more, ["Any effort"] + WorkoutLibrary.EFFORTS)
	_tss = _options(more, MAX_TSS.map(func(d): return d[0]))
	_sort = _options(more, WorkoutLibrary.SORTS.map(func(s): return tr("Sort: %s") % tr(s)))
	var status := UI.row(parent, 8)
	_count = UI.label(status, "", "MutedLabel")
	_count.size_flags_horizontal = SIZE_EXPAND_FILL
	UI.button(status, "Reset filters", _reset)


func _options(parent: Control, items: Array) -> OptionButton:
	var node := OptionButton.new()
	for item in items:
		node.add_item(item)
	node.focus_mode = FOCUS_NONE
	node.item_selected.connect(func(_i): _refresh_list())
	parent.add_child(node)
	UI._menu_focus(node)  # the filters are reachable with the keyboard too
	return node


## Chips act as one-choice groups.
func _pick_tab(index: int) -> void:
	_tab = WorkoutLibrary.TABS[index]
	for i in _tab_chips.size():
		_tab_chips[i].set_pressed_no_signal(i == index)
	_refresh_list()


func _pick_race(race: String) -> void:
	_race = race
	for chip in _race_chips:
		chip.set_pressed_no_signal(chip.text == race)
	_refresh_list()


func _pick_goal(goal: String) -> void:
	_goal = goal
	for chip in _goal_chips:
		chip.set_pressed_no_signal(chip.text == goal)
	_refresh_list()


func _pick_length(index: int) -> void:
	_length = index
	for i in _length_chips.size():
		_length_chips[i].set_pressed_no_signal(i == index)
	_refresh_list()


func _reset() -> void:
	_search.text = ""
	_effort.selected = 0
	_tss.selected = 0
	_sort.selected = 0
	_pick_length(0)
	_pick_race("Any race")
	_pick_goal("All goals")


func _refresh_list() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var kept: Control = null  # the row (or star) the keyboard was on, found again after the rebuild
	if focused and _list.is_ancestor_of(focused):
		kept = focused if focused.has_meta("workout") else focused.get_parent().get_parent()
	for child in _list.get_children():
		child.queue_free()
	var f := {"search": _search.text, "min_minutes": LENGTHS[_length][1], "max_minutes": LENGTHS[_length][2],
		"max_tss": MAX_TSS[_tss.selected][1]}
	if _goal != "All goals":
		f.goal = _goal
	if _race != "Any race":
		f.race = _race
	if _effort.selected > 0:
		f.effort = WorkoutLibrary.EFFORTS[_effort.selected - 1]
	var all := WorkoutLibrary.entries()
	for i in _tab_chips.size():  # counts ignore the filters
		_tab_chips[i].text = "%s %d" % [tr(WorkoutLibrary.TABS[i]), WorkoutLibrary.in_tab(all, WorkoutLibrary.TABS[i]).size()]
	var in_tab := WorkoutLibrary.in_tab(all, _tab)
	var list := WorkoutLibrary.sort(WorkoutLibrary.filter(in_tab, f), WorkoutLibrary.SORTS[_sort.selected])
	_count.text = (tr("%d workout") if list.size() == 1 else tr("%d workouts")) % list.size()
	if in_tab.is_empty():
		var empty := UI.label(_list, "Import a .zwo, .erg, .mrc or .fit file, or save your own version of a workout.", "MutedLabel")
		if _tab == "Favourites":
			empty.text = "Star a workout to keep it here."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif list.is_empty():
		UI.label(_list, "No workout matches these filters.", "MutedLabel")
	for e in list:
		_row(e)
	if kept:
		for row in _list.get_children():
			if row.has_meta("workout") and row.get_meta("workout") == kept.get_meta("workout") and not row.is_queued_for_deletion():
				(row if focused == kept else row.get_node(row.focus_neighbor_right)).grab_focus()


## A whole-row button: name, goal · length · TSS, a mini chart, and the favourite star.
func _row(e: Dictionary) -> void:
	var row := Button.new()
	row.custom_minimum_size.y = 62
	row.focus_mode = FOCUS_NONE
	row.set_meta("workout", e.name)
	row.pressed.connect(_open.bind(e))
	var selected: bool = e.id == _entry.get("id")
	row.theme_type_variation = "SelectedRow" if selected else "ListRow"
	_list.add_child(row)
	UI._menu_focus(row)
	var line := UI.row(row, 12)
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	var names := VBoxContainer.new()
	names.size_flags_horizontal = SIZE_EXPAND_FILL
	names.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(names)
	var title := UI.label(names, e.name)
	title.add_theme_font_override("font", UI.font(UI.TEXT_BOLD_FONT))
	var info := UI.label(names, "%s · %s · %d TSS" % [tr(e.goal), _minutes(e.duration), e.tss], "MutedLabel")
	if selected:
		title.add_theme_color_override("font_color", UI.C.on_accent)
		info.add_theme_color_override("font_color", Color(UI.C.on_accent, 0.7))
	if not UI.is_compact(get_viewport().get_visible_rect().size):
		var mini := WorkoutGraph.new()
		mini.labels = false
		mini.custom_minimum_size = Vector2(96, 30)
		mini.size_flags_vertical = SIZE_SHRINK_CENTER
		mini.segments = WorkoutLibrary.segments(e)
		mini.mouse_filter = MOUSE_FILTER_IGNORE
		line.add_child(mini)
	var star := StarButton.new()
	star.button_pressed = e.favorite
	star.toggled.connect(func(on):
		WorkoutLibrary.set_favorite(e.id, on)
		_refresh_list())
	line.add_child(star)
	UI._menu_focus(star)  # Right from a row reaches its star, Left goes back
	row.focus_neighbor_right = row.get_path_to(star)
	star.focus_neighbor_left = star.get_path_to(row)
	for label in names.get_children():
		label.mouse_filter = MOUSE_FILTER_IGNORE


func _open(entry: Dictionary) -> void:
	_entry = entry
	_params = entry.params.duplicate()
	for child in _details.get_children():
		child.queue_free()
	var compact := UI.is_compact(get_viewport().get_visible_rect().size)
	UI.label(_details, "%s · %s" % [tr(entry.goal), tr(entry.effort)], "MutedLabel").visible = not compact
	UI.label(_details, entry.name, "SectionLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats = _stat_grid(_details, compact)
	_graph = _chart(_details, compact)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	var template := WorkoutLibrary.template(entry.template)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	if entry.source != "import":  # imported blocks are not editable
		UI.label(body, "Adjust", "MutedLabel")
		body.add_child(grid)
	for name in template.get("params", {}):
		var spec: Dictionary = template.params[name]
		UI.label(grid, spec.label)
		var spin := SpinBox.new()
		spin.min_value = spec.min
		spin.max_value = spec.max
		spin.step = spec.get("step", 1)
		spin.value = _params[name]
		spin.custom_minimum_size = Vector2(110, UI.MIN_TOUCH)
		spin.value_changed.connect(func(v): _params[name] = v; _update())
		grid.add_child(spin)
	UI.label(body, "Blocks", "MutedLabel")
	_blocks = VBoxContainer.new()
	body.add_child(_blocks)
	if entry.source == "import":
		UI.button(body, "Delete", func(): UI.confirm(self, tr("Delete %s?") % entry.name, "Delete", func():
			WorkoutLibrary.delete_import(entry.id)
			_open_first()))
	var variant := BoxContainer.new()  # an HBoxContainer can't turn vertical
	variant.add_theme_constant_override("separation", 8)
	body.add_child(variant)
	variant.vertical = compact  # the name field above the button when the panel is narrow
	variant.visible = entry.source != "import"
	var variant_name := LineEdit.new()
	variant_name.placeholder_text = "Name for your version"
	variant_name.size_flags_horizontal = SIZE_EXPAND_FILL
	variant.add_child(variant_name)
	UI.button(variant, "Save as mine", func():
		var name := variant_name.text.strip_edges()
		WorkoutLibrary.save_variant(entry.template, name if name else tr("%s (mine)") % tr(entry.name), _params)
		_refresh_list())
	_start.disabled = false
	_update()
	_refresh_list()


func _stat_grid(parent: Control, compact: bool) -> Array:
	var stats := GridContainer.new()
	stats.columns = 2 if compact else 4
	stats.add_theme_constant_override("h_separation", 18)
	parent.add_child(stats)
	var size := "SectionLabel" if compact else "MetricLabel"
	var captions := ["Time", "Load", "Intensity", "Peak"] if compact else ["Total time", "Training load", "Intensity", "Peak target"]
	return [UI.metric(stats, captions[0], "", size), UI.metric(stats, captions[1], "TSS", size),
		UI.metric(stats, captions[2], "IF", size), UI.metric(stats, captions[3], "W", size)]


func _chart(parent: Control, compact: bool) -> WorkoutGraph:
	var graph := WorkoutGraph.new()
	graph.ftp = Profile.data.ftp_w
	graph.custom_minimum_size.y = 48 if compact else 110
	parent.add_child(graph)
	return graph


## Shows the 4 stats and the chart of segments.
static func _fill(stats: Array, graph: WorkoutGraph, segments: Array) -> void:
	var m := WorkoutLibrary.metrics(segments)
	var peak := 0.0
	for s in segments:
		peak = maxf(peak, maxf(s.from, s.to))
	stats[0].set_value(RiderProfile.format_duration(m.duration))
	stats[1].set_value(str(roundi(m.tss)))
	stats[2].set_value("%.2f" % m.if)
	stats[3].set_value(str(roundi(peak / 100.0 * graph.ftp)))
	graph.segments = segments


func _update() -> void:
	var segments := WorkoutLibrary.segments(_entry, _params)
	var ftp: int = Profile.data.ftp_w
	_fill(_stats, _graph, segments)
	for child in _blocks.get_children():
		child.queue_free()
	for s in segments:
		var line := UI.row(_blocks, 8)
		var dot := ColorRect.new()
		dot.color = WorkoutGraph.zone_colour((s.from + s.to) / 2.0)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(dot)
		UI.label(line, block_text(s, ftp))


static func block_text(s: Dictionary, ftp: int) -> String:
	var from := roundi(s.from / 100.0 * ftp)
	var to := roundi(s.to / 100.0 * ftp)
	var watts := "%d W" % from if from == to else TranslationServer.translate("%d to %d W") % [from, to]
	var on_feel := " (%s)" % TranslationServer.translate("on feel") if WorkoutPlayer.is_on_feel(s) else ""
	return TranslationServer.translate("%d:%02d at %s%s") % [s.duration / 60, s.duration % 60, watts, on_feel]


static func _minutes(seconds: int) -> String:
	return "%d min" % roundi(seconds / 60.0)


## Preview card over the screen (a card, not a system dialog): nothing is stored until Save.
func _preview(file_name: String, bytes: PackedByteArray) -> void:
	var r := WorkoutImport.parse(file_name, bytes, Profile.data.ftp_w)
	_message.text = r.message
	_message.visible = not r.ok
	if not r.ok:
		return
	var compact := UI.is_compact(get_viewport().get_visible_rect().size)
	var m := UI.modal(self, "Import workout")
	var card := m.body
	var name_edit := LineEdit.new()
	name_edit.text = r.name
	name_edit.custom_minimum_size.y = UI.MIN_TOUCH
	card.add_child(name_edit)
	_fill(_stat_grid(card, compact), _chart(card, compact), r.segments)
	UI.label(card, (tr("%d block") if r.segments.size() == 1 else tr("%d blocks")) % r.segments.size(), "MutedLabel")
	for note in r.notes:
		UI.status(card, note, "warn").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(card, "Nothing is saved until you press Save.", "MutedLabel")
	card.move_child(m.buttons, -1)  # buttons last, under the preview
	m.add_button("Cancel", "normal", Callable())
	m.add_button("Save workout", "primary", func():
		var id := WorkoutLibrary.save_import(name_edit.text.strip_edges() if name_edit.text.strip_edges() else r.name, r.segments)
		_pick_tab(WorkoutLibrary.TABS.find("My imports"))
		_open(WorkoutLibrary.entries().filter(func(e): return e.id == id)[0]))


func _ride() -> void:
	WorkoutLibrary.selected = {"name": _entry.name, "template": _entry.template, "segments": WorkoutLibrary.segments(_entry, _params)}
	UI.go(get_tree(), "free_ride")
