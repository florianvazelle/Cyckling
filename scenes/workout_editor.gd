class_name WorkoutEditor
extends Control
## Builds or edits the rider's own workout: a name, the live chart and totals, one row per block, repeat groups.
## The model is WorkoutEdit's items; value changes update them in place, structural ones rebuild the rows.

const KINDS := [["steady", "Steady", "Add steady"], ["ramp", "Ramp", "Add ramp"], ["free", "Free ride", "Add free ride"]]
const NEW_BLOCKS := {"steady": {"kind": "steady", "duration": 300, "from": 60.0, "to": 60.0},
	"ramp": {"kind": "ramp", "duration": 600, "from": 50.0, "to": 75.0},
	"free": {"kind": "free", "duration": 600, "from": 50.0, "to": 50.0}}

## Set before opening: {id ("" for a new workout or a copy), name, segments, layout}.
static var pending := {}

var _id := ""
var _items := []
var _dirty := false
var _compact := false
var _name: LineEdit
var _time: UI.Metric
var _load: UI.Metric
var _intensity: UI.Metric
var _graph: WorkoutGraph
var _message: Label
var _rows: VBoxContainer
var _slots := {}  # "item/block/slot" -> control, to give the focus back after a rebuild
var _want := ""


func _ready() -> void:
	var p := pending
	pending = {}
	_id = p.get("id", "")
	_items = WorkoutEdit.items_from(p.get("segments", []), p.get("layout", []))
	_compact = UI.is_compact(get_viewport().get_visible_rect().size)
	var box := UI.screen(self, "Edit workout" if _id else "New workout", true, 900.0)
	var body := box
	if _compact:  # one scroll for the name, totals, chart and rows: fixed ones would leave room for a single row
		body = UI.scroll(box, 8)
		(body.get_parent() as ScrollContainer).follow_focus = true
	var top := BoxContainer.new()  # the name beside the totals; small windows stack them
	top.vertical = _compact
	top.add_theme_constant_override("separation", 16)
	body.add_child(top)
	_name = UI.field(top, "Name", tr("My workout"))
	_name.text = p.get("name", tr("My workout"))
	_name.text_changed.connect(func(_t): _dirty = true)
	var stats := UI.row(top, 18)
	var size := "SectionLabel" if _compact else "MetricLabel"
	_time = UI.metric(stats, "Time", "", size)
	_load = UI.metric(stats, "Load", "TSS", size)
	_intensity = UI.metric(stats, "Intensity", "IF", size)
	_graph = WorkoutGraph.new()
	_graph.ftp = Profile.data.ftp_w
	_graph.labels = not _compact
	_graph.custom_minimum_size.y = 40 if _compact else 90
	body.add_child(_graph)
	_message = UI.error_label(body)
	_message.visible = false
	if _compact:
		_rows = VBoxContainer.new()
		_rows.add_theme_constant_override("separation", 8)
		body.add_child(_rows)
	else:
		_rows = UI.scroll(box, 8)
		(_rows.get_parent() as ScrollContainer).follow_focus = true  # arrow keys bring the focused row into view
	UI.footer(box, _back, "Save", _save)
	_rebuild()


## The rows again from the items, then the focus back where it was.
func _rebuild() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_slots.clear()
	for i in _items.size():
		var item: Dictionary = _items[i]
		if item.has("blocks"):
			_group(i, item)
		else:
			_block(_rows, i, -1, item)
	var add := UI.row(_rows, 8)
	for k in KINDS:
		_slots["add/%s" % k[0]] = UI.button(add, k[2], _add.bind(k[0]))
	_refresh()
	var target: Control = _slots.get(_want)
	if target == null and _want != "":
		target = _slots.get("add/steady")
	if target:
		target.grab_focus.call_deferred()
	_want = ""


func _group(i: int, item: Dictionary) -> void:
	var inner := UI.card(_rows)
	var head := UI.row(inner, 8)
	UI.label(head, "Repeat", "SectionLabel").size_flags_vertical = SIZE_SHRINK_CENTER
	var times := _spin(head, WorkoutEdit.LIMITS.times[0], WorkoutEdit.LIMITS.times[1], 1, "×", item.times)
	times.value_changed.connect(func(v): item.times = int(v); _changed())
	_slots["%d/-1/times" % i] = times
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(gap)
	_slots["%d/-1/ungroup" % i] = UI.button(head, "Ungroup", _ungroup.bind(i))
	for j in item.blocks.size():
		_block(inner, i, j, item.blocks[j])


## One block: kind, duration, target(s) with watts, then move, duplicate, group and delete.
func _block(parent: Control, i: int, j: int, b: Dictionary) -> void:
	var key := "%d/%d/" % [i, j]
	var row: Container = VBoxContainer.new() if _compact else HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var fields: Container = HFlowContainer.new() if _compact else row  # small windows: controls wrap, actions below
	if _compact:
		row.add_child(fields)
	var kind := OptionButton.new()
	kind.custom_minimum_size.y = UI.MIN_TOUCH
	for k in KINDS:
		kind.add_item(k[1])
	kind.selected = KINDS.map(func(k): return k[0]).find(b.kind)
	kind.item_selected.connect(func(index): _set_kind(i, j, KINDS[index][0]))
	fields.add_child(kind)
	_slots[key + "kind"] = kind
	var minutes := _spin(fields, 0, WorkoutEdit.LIMITS.duration[1] / 60, 1, "", b.duration / 60, " min")
	var seconds := _spin(fields, 0, 55, WorkoutEdit.LIMITS.duration[2], "", b.duration % 60, " s")
	var set_duration := func(_v):
		b.duration = WorkoutEdit.clamp_block(b.merged({"duration": int(minutes.value) * 60 + int(seconds.value)}, true)).duration
		minutes.set_value_no_signal(b.duration / 60)
		seconds.set_value_no_signal(b.duration % 60)
		_changed()
	minutes.value_changed.connect(set_duration)
	seconds.value_changed.connect(set_duration)
	_slots[key + "min"] = minutes
	if b.kind != "free":
		var watts := UI.label(fields, "", "MutedLabel")
		var show_watts := func():
			var w := roundi(b.from / 100.0 * Profile.data.ftp_w)
			var w2 := roundi(b.to / 100.0 * Profile.data.ftp_w)
			watts.text = "%d W" % w if b.kind == "steady" else tr("%d to %d W") % [w, w2]
		var from := _spin(fields, WorkoutEdit.LIMITS.pct[0], WorkoutEdit.LIMITS.pct[1], 1, "", b.from, " %")
		from.value_changed.connect(func(v):
			b.from = v
			if b.kind == "steady":
				b.to = v
			show_watts.call()
			_changed())
		if b.kind == "ramp":
			var to := _spin(fields, WorkoutEdit.LIMITS.pct[0], WorkoutEdit.LIMITS.pct[1], 1, "", b.to, " %")
			to.value_changed.connect(func(v): b.to = v; show_watts.call(); _changed())
		fields.move_child(watts, -1)
		watts.size_flags_vertical = SIZE_SHRINK_CENTER
		show_watts.call()
	var actions := UI.row(row, 4)
	if not _compact:
		actions.size_flags_horizontal = SIZE_EXPAND_FILL
		actions.alignment = BoxContainer.ALIGNMENT_END
	_slots[key + "up"] = UI.icon_button(actions, "chevron-up", "Move up", _move.bind(i, j, -1))
	_slots[key + "down"] = UI.icon_button(actions, "chevron-down", "Move down", _move.bind(i, j, 1))
	_slots[key + "copy"] = UI.icon_button(actions, "copy", "Duplicate", _duplicate.bind(i, j))
	if j < 0 and i + 1 < _items.size():
		_slots[key + "group"] = UI.icon_button(actions, "list", "Repeat with the next block", _group_next.bind(i))
	_slots[key + "delete"] = UI.icon_button(actions, "trash", "Delete", _delete.bind(i, j))


func _spin(parent: Control, low: float, high: float, step: float, prefix: String, value: float, suffix := "") -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.prefix = prefix
	spin.suffix = suffix
	spin.value = value
	spin.custom_minimum_size = Vector2(96 if _compact else 110, UI.MIN_TOUCH)
	parent.add_child(spin)
	return spin


## The list holding a block: the items, or its group's blocks.
func _list(i: int, j: int) -> Array:
	return _items if j < 0 else _items[i].blocks


func _changed() -> void:
	_dirty = true
	_message.visible = false
	_refresh()


func _refresh() -> void:
	var segments: Array = WorkoutEdit.flatten(_items).segments
	_graph.segments = segments
	var m := WorkoutLibrary.metrics(segments)
	_time.value.text = RiderProfile.format_duration(m.duration)
	_load.value.text = str(roundi(m.tss))
	_intensity.value.text = "%.2f" % m.if


func _structure(focus: String) -> void:
	_dirty = true
	_message.visible = false
	_want = focus
	_rebuild()


func _add(kind: String) -> void:
	_items.append(NEW_BLOCKS[kind].duplicate())
	_structure("%d/-1/kind" % (_items.size() - 1))


func _set_kind(i: int, j: int, kind: String) -> void:
	var b: Dictionary = _list(i, j)[i if j < 0 else j]
	b.kind = kind
	if kind == "ramp" and b.from == b.to:
		b.to = minf(b.from + 20.0, WorkoutEdit.LIMITS.pct[1])
	_list(i, j)[i if j < 0 else j] = WorkoutEdit.clamp_block(b)
	_structure("%d/%d/kind" % [i, j])


func _move(i: int, j: int, step: int) -> void:
	var list := _list(i, j)
	var at := i if j < 0 else j
	var to := at + step
	if to < 0 or to >= list.size():
		return
	var item = list[at]
	list[at] = list[to]
	list[to] = item
	_structure("%d/%d/%s" % [to if j < 0 else i, -1 if j < 0 else to, "up" if step < 0 else "down"])


func _duplicate(i: int, j: int) -> void:
	var list := _list(i, j)
	var at := i if j < 0 else j
	list.insert(at + 1, list[at].duplicate(true))
	_structure("%d/%d/copy" % [i + 1 if j < 0 else i, -1 if j < 0 else j + 1])


func _delete(i: int, j: int) -> void:
	var list := _list(i, j)
	list.remove_at(i if j < 0 else j)
	if j >= 0 and list.is_empty():
		_items.remove_at(i)  # a group with no block left goes too
	_structure("%d/%d/kind" % [i, maxi(j - 1, 0)] if j > 0 else "%d/-1/kind" % maxi(i - 1, 0))


## A block and the next item repeat together: a new group of two, or the block joins the next group.
func _group_next(i: int) -> void:
	var b: Dictionary = _items[i]
	var next: Dictionary = _items[i + 1]
	if next.has("blocks"):
		next.blocks.push_front(b)
		_items.remove_at(i)
	else:
		_items[i] = {"times": 2, "blocks": [b, next]}
		_items.remove_at(i + 1)
	_structure("%d/-1/times" % i)


func _ungroup(i: int) -> void:
	var group: Dictionary = _items[i]
	_items.remove_at(i)
	for j in group.blocks.size():
		_items.insert(i + j, group.blocks[j])
	_structure("%d/-1/kind" % i)


func _save() -> void:
	var name := _name.text.strip_edges()
	var reason := WorkoutEdit.validate(_items, name)
	if reason:
		_message.text = tr(reason)
		_message.visible = true
		return
	var flat := WorkoutEdit.flatten(_items)
	if _id:
		WorkoutLibrary.update_own(_id, name, flat.segments, flat.layout)
	else:
		_id = WorkoutLibrary.save_built(name, flat.segments, flat.layout)
	_dirty = false
	_leave()


func _back() -> void:
	if not _dirty:
		_leave()
		return
	UI.confirm(self, "Discard your changes to this workout?", "Discard", _leave)


func _leave() -> void:
	WorkoutsScreen.open_id = _id
	UI.go(get_tree(), "workouts_screen")
