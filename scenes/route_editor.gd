class_name RouteEditor
extends Control
## Draws the rider's own route on the road pack's map (RouteDraft, RouteDrawMap): a name, distance and climbing,
## the elevation profile, undo and clear, then Save or Ride. Opened from the routes screen.

## Set before opening: {id} of a drawn route to edit, or {} for a new one.
static var pending := {}

var _id := ""
var _dirty := false
var _draft := RouteDraft.new()
var _name: LineEdit
var _distance: UI.Metric
var _climbing: UI.Metric
var _map: RouteDrawMap
var _level: Label
var _hint := ""  # the editor's own notification, cleared once a tap is accepted
var _profile: ElevationProfile
var _opened := false


func _ready() -> void:
	var p := pending
	pending = {}
	_id = p.get("id", "")
	var compact := UI.is_compact(get_viewport().get_visible_rect().size)
	var box := UI.screen(self, "Edit route" if _id else "New route", true, UI.WIDE_WIDTH)
	var top := UI.row(box, 16)
	_name = UI.field(top, "Name", tr("My route"))
	_name.text = tr("My route")
	_name.text_changed.connect(func(_t): _dirty = true)
	var stats := UI.row(top, 18)
	var size := "SectionLabel" if compact else "MetricLabel"
	_distance = UI.metric(stats, "Distance", "", size)
	_climbing = UI.metric(stats, "Climbing", "m", size)
	_map = RouteDrawMap.new()
	_map.size_flags_vertical = SIZE_EXPAND_FILL
	if compact:
		_map.custom_minimum_size.y = 60  # whatever the name, totals, profile and buttons leave
	box.add_child(_map)
	_level = UI.label(_map, "", "MutedLabel")
	_level.position = Vector2(10, 6)
	_level.add_theme_color_override("font_outline_color", UI.C.bg)
	_level.add_theme_constant_override("outline_size", 6)
	_level.mouse_filter = MOUSE_FILTER_IGNORE
	_map.add_to_group("notify_anchor")  # hints sit at the bottom of the map
	_map.set_meta("notify_side", "bottom")
	_profile = ElevationProfile.new()
	_profile.custom_minimum_size = Vector2(0, 30 if compact else 64)
	box.add_child(_profile)
	var bar := UI.footer(box, _back, "Ride", _ride)
	var main := bar.get_node("Main")
	for b in [UI.button(bar, "Undo", _undo), UI.button(bar, "Clear", _clear), UI.button(bar, "Save", _save)]:
		bar.move_child(b, main.get_index())
	if not _draft.open():
		_say(tr("Install a map pack with roads to draw routes. Older packs must be rebuilt."))
		return
	if _id:
		var saved := RouteLibrary.drawn(_id)
		if saved.is_empty() or not _draft.restore(saved.track, saved.layout):
			_say(tr("This route can't be read."), "error")
		else:
			_name.text = saved.name
	_map.tapped.connect(_on_tap)
	_map.view_settled.connect(_on_view)
	_map.resized.connect(_first_view, CONNECT_ONE_SHOT)
	_refresh()


## Once the map has its size: the whole pack, or the route being edited.
func _first_view() -> void:
	_map.open(_draft)
	var t := _draft.track()
	if t.size() >= 2:
		var area := [90.0, 180.0, -90.0, -180.0]
		for q in t:
			area = [minf(area[0], q[0]), minf(area[1], q[1]), maxf(area[2], q[0]), maxf(area[3], q[1])]
		_map.fit(area)
	_opened = true


func _on_view() -> void:
	_map.fine = _draft.set_view(_map.area())
	_map.refresh_roads()
	_level.text = tr("Every road") if _map.fine else tr("Big roads only: zoom in for every road")


func _on_tap(lat: float, lon: float) -> void:
	var reason := _draft.add(lat, lon, _map.fine)
	_say(tr(reason) if reason else "")
	if not reason:
		_dirty = true
		_refresh()


## Shows a hint or failure as a notification; "" takes back the editor's own one, never another screen's message.
func _say(text: String, kind := "warn") -> void:
	if text:
		Notify.say(text, kind)
	elif _hint and Notify.text == _hint:
		Notify.clear()
	_hint = text


func _undo() -> void:
	_draft.undo()
	_say("")
	_dirty = true
	_refresh()


func _clear() -> void:
	if _draft.points.is_empty():
		return
	UI.confirm(self, "Clear every point of this route?", "Clear", func():
		_draft.clear()
		_dirty = true
		_refresh())


func _refresh() -> void:
	var route := _draft.to_route(_name.text)
	_distance.set_value(Profile.format_distance(route.distance if route else 0.0))
	_climbing.set_value("%d" % roundi(route.ascent if route else 0.0))
	_profile.route = route
	_map.queue_redraw()


## Saves; returns whether it did, with the reason shown when not.
func _store() -> bool:
	var name := _name.text.strip_edges()
	if name == "":
		_say(tr("Give the route a name."))
		return false
	if _draft.legs.is_empty():
		_say(tr("A route needs at least two points."))
		return false
	var result := RouteLibrary.save_drawn(_id, name, _draft)
	if not result.ok:
		_say(result.message, "error")
		return false
	_id = result.id
	_dirty = false
	return true


func _save() -> void:
	if _store():
		_leave()


func _ride() -> void:
	if not _store():
		return
	RouteLibrary.selected = RouteLibrary.load_route(_id)
	RouteLibrary.selected_id = _id
	if RouteLibrary.selected == null:
		_say(tr("This route can't be read."), "error")
		return
	UI.go(get_tree(), "free_ride")


func _back() -> void:
	if not _dirty:
		_leave()
		return
	UI.confirm(self, "Discard your changes to this route?", "Discard", _leave)


func _leave() -> void:
	RoutesScreen.open_id = _id
	UI.go(get_tree(), "routes_screen")
