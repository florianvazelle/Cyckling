class_name RoutesScreen
extends Control
## Bundled, imported and drawn routes, GPX import, the route editor, map packs (real terrain), and the start of a
## free ride.

## The route to select when the screen opens, set by the route editor; "" for the first.
static var open_id := ""

var _list: VBoxContainer
var _message: Label
var _draw: Button  # New route: enabled once a pack with roads is installed
var _selected := ""  # the route the footer's Ride starts


func _ready() -> void:
	var box := UI.screen(self, "Routes")
	var head := BoxContainer.new()  # the intro beside the buttons; small windows put it above them
	head.vertical = UI.is_compact(get_viewport().get_visible_rect().size)
	head.add_theme_constant_override("separation", 6 if head.vertical else 12)
	box.add_child(head)
	var intro := UI.label(head, "Real roads with their real gradient. Bring your own as a GPX file.", "MutedLabel")
	intro.size_flags_horizontal = SIZE_EXPAND_FILL
	intro.size_flags_vertical = SIZE_SHRINK_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var top := UI.row(head)
	if not OS.has_feature("web"):  # packs are hundreds of MB: not in browser storage for now
		_draw = UI.button(top, "New route", func(): _edit(""))
	UI.button(top, "Import GPX", func(): FilePicker.open_text(self, "gpx", _on_file))
	if not OS.has_feature("web"):
		UI.button(top, "Import map pack", func(): FilePicker.open_path(self, "ridepack", _on_pack))
	_list = UI.scroll(box, 6)
	_selected = open_id
	open_id = ""
	_message = UI.error_label(box)
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"), "Ride", func(): _ride(_selected))
	_refresh()


## One row per route; pressing a row selects it, pressing the selected row rides it.
func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	if _draw:  # a pack was imported or deleted
		_draw.disabled = not RouteDraft.available()
		_draw.tooltip_text = tr("Install a map pack with roads to draw routes. Older packs must be rebuilt.") \
			if _draw.disabled else ""
	var routes := RouteLibrary.list()
	if routes.filter(func(e): return e.id == _selected).is_empty():
		_selected = routes[0].id if routes else ""
	for e in routes:
		var detail := tr("%s · %d m climbing · %s") % [Profile.format_distance(e.distance), roundi(e.ascent),
			tr("bundled") if e.bundled else (tr("drawn") if e.has("drawn") else tr("imported"))]
		if e.real_terrain:
			detail += " · " + tr("real terrain")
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
		if e.has("drawn") and RouteDraft.available():
			var edit := UI.button(line, "Edit", _edit.bind(e.id))
			edit.mouse_filter = MOUSE_FILTER_STOP
		if not e.bundled:
			var delete := UI.button(line, "Delete", func(): UI.confirm(self, tr("Delete %s?") % e.name, "Delete", func():
				RouteLibrary.delete(e.id)
				_refresh()))
			delete.mouse_filter = MOUSE_FILTER_STOP  # inside the row, it takes its own clicks
	var packs := RidePacks.list()
	if packs:
		UI.section(_list, "Map packs")
	for p in packs:
		var detail := String.humanize_size(p.size)
		if p.format < 2:
			detail += " · " + tr("rebuild it to draw routes")
		var line: HBoxContainer = UI.list_row(_list, p.name, detail, func(): pass, false).get_child(0)
		var delete := UI.button(line, "Delete", func(): UI.confirm(self, tr("Delete %s?") % p.name, "Delete", func():
			RidePacks.delete(p.id)
			_refresh()))
		delete.mouse_filter = MOUSE_FILTER_STOP
	# At the end of the list, not fixed below it: with pack credits it is 4 lines, too many for a small window.
	var credit := UI.label(_list, RouteLibrary.CREDIT, "MutedLabel")
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED  # pack credits are kept as written
	credit.text = "\n".join([tr(RouteLibrary.CREDIT)] + RidePacks.credits())


func _edit(id: String) -> void:
	RouteEditor.pending = {"id": id}
	UI.go(get_tree(), "route_editor")


func _on_pack(file_name: String, path: String) -> void:
	UI.show_result(_message, RidePacks.import(path, file_name))
	_refresh()


func _on_file(file_name: String, text: String) -> void:
	UI.show_result(_message, RouteLibrary.import_gpx(text, file_name))
	_refresh()


func _ride(id: String) -> void:
	if id == "":
		return
	RouteLibrary.selected = RouteLibrary.load_route(id)
	RouteLibrary.selected_id = id
	if RouteLibrary.selected == null:
		UI.show_result(_message, {"ok": false, "message": "This route can't be read."})
		return
	UI.go(get_tree(), "free_ride")
