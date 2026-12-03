extends Control
## Saved rides, newest first. Each opens its report, where it can be exported or deleted.

var _list: VBoxContainer
var _error: Label
var _unreadable := {}  # ids found unreadable when opened; the index doesn't know yet


func _ready() -> void:
	var box := UI.screen(self, "History")
	_list = UI.scroll(box, 6)
	_error = UI.error_label(box)
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	var rides := RideHistory.list()
	if rides.is_empty():
		UI.label(_list, "No rides yet. Finished rides show up here.", "MutedLabel")
	for entry in rides:
		var date := Time.get_datetime_string_from_unix_time(int(entry.start) + Time.get_time_zone_from_system().bias * 60, true)
		if entry.get("unreadable", false) or _unreadable.has(entry.id):
			var line: HBoxContainer = UI.list_row(_list, tr("Unreadable ride"),
				tr("%s · this ride can't be read, so it can only be deleted") % date.left(16), func(): pass).get_child(0)
			line.get_child(1).add_theme_color_override("font_color", UI.C.error)
			var delete := UI.button(line, "Delete", func(): UI.confirm(self, "Delete this ride?", "Delete", _delete.bind(entry.id)))
			delete.mouse_filter = MOUSE_FILTER_STOP
			continue
		UI.list_row(_list, entry.get("title", "Free ride"), "%s  ·  %s · %s · %s W · TSS %s" % [date.left(16),
			RiderProfile.format_duration(int(entry.moving_time)), Profile.format_distance(entry.distance),
			UI.num(entry.avg_power), UI.num(entry.tss)], _open.bind(entry))


func _open(entry: Dictionary) -> void:
	var ride = RideHistory.load_ride(entry.id)
	if ride == null:
		_unreadable[entry.id] = true
		_error.text = "That ride can't be read; it can only be deleted."
		_refresh()
		return
	RideReport.open(get_tree(), ride, "history")


func _delete(id: String) -> void:
	var err := RideHistory.delete(id)
	_error.text = "" if err == OK else tr("Could not delete the ride: %s") % error_string(err)
	_refresh()
