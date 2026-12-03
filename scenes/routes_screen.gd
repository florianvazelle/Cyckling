extends Control
## Bundled and imported routes, GPX import, and the start of a free ride.

var _list: VBoxContainer
var _message: Label
var _selected := ""  # the route the footer's Ride starts


func _ready() -> void:
	var box := UI.screen(self, "Routes")
	var top := UI.row(box)
	var intro := UI.label(top, "Real roads with their real gradient. Bring your own as a GPX file.", "MutedLabel")
	intro.size_flags_horizontal = SIZE_EXPAND_FILL
	intro.size_flags_vertical = SIZE_SHRINK_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(top, "Import GPX", func(): FilePicker.open_text(self, "gpx", _on_file))
	_list = UI.scroll(box, 6)
	_message = UI.error_label(box)
	var credit := UI.label(box, RouteLibrary.CREDIT, "MutedLabel")
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"), "Ride", func(): _ride(_selected))
	_refresh()


## One row per route; pressing a row selects it, pressing the selected row rides it.
func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	var routes := RouteLibrary.list()
	if routes.filter(func(e): return e.id == _selected).is_empty():
		_selected = routes[0].id if routes else ""
	for e in routes:
		var detail := tr("%s · %d m climbing · %s") % [Profile.format_distance(e.distance), roundi(e.ascent),
			tr("bundled") if e.bundled else tr("imported")]
		var on: bool = e.id == _selected
		var line: HBoxContainer = UI.list_row(_list, e.name, detail, func():
			if _selected == e.id:
				_ride(e.id)
			else:
				_selected = e.id
				_refresh(), on).get_child(0)
		if not e.has_elevation:
			var flat := UI.status(line, "No elevation data: ridden flat", "warn")
			flat.size_flags_vertical = SIZE_SHRINK_CENTER
			if on:
				flat.add_theme_color_override("font_color", UI.C.on_accent)
			line.move_child(flat, 1)
		if not e.bundled:
			var delete := UI.button(line, "Delete", func(): UI.confirm(self, tr("Delete %s?") % e.name, "Delete", func():
				RouteLibrary.delete(e.id)
				_refresh()))
			delete.mouse_filter = MOUSE_FILTER_STOP  # inside the row, it takes its own clicks


func _on_file(file_name: String, text: String) -> void:
	var result := RouteLibrary.import_gpx(text, file_name)
	_message.text = result.message
	_refresh()


func _ride(id: String) -> void:
	if id == "":
		return
	RouteLibrary.selected = RouteLibrary.load_route(id)
	RouteLibrary.selected_id = id
	if RouteLibrary.selected == null:
		_message.text = "This route can't be read."
		return
	UI.go(get_tree(), "free_ride")
