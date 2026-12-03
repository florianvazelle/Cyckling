class_name RideReport
extends Control
## The report of one ride: title and date, 4 big numbers, power and heart rate chart, laps, time in zones,
## and the actions for a ride just finished (Save) or one opened from the history (Close).

const ZONE_NAMES := ["Recovery", "Endurance", "Tempo", "Threshold", "VO2max", "Anaerobic", "Neuromuscular"]

## The ride to show: {ride, mode ("after_ride", "history" or "demo"), note}.
static var pending := {}

var _ride: Dictionary
var _mode: String
var _message: Label


static func open(tree: SceneTree, ride: Dictionary, mode: String, note := "") -> void:
	pending = {"ride": ride, "mode": mode, "note": note}
	UI.go(tree, "ride_report")


func _ready() -> void:
	_ride = pending.ride
	_mode = pending.mode
	var s: Dictionary = _ride.summary
	var compact := UI.is_compact(get_viewport().get_visible_rect().size)
	var page := UI.screen(self, RideHistory.title(_ride))
	var date := UI.label(page.get_child(0).get_child(0), HudFormat.date_line(int(_ride.start)), "MutedLabel")
	date.add_theme_color_override("font_color", Color(UI.C.text, 0.85))
	date.size_flags_vertical = SIZE_SHRINK_CENTER
	date.visible = not compact
	var content := UI.scroll(page, 14)
	if compact:
		UI.label(content, HudFormat.date_line(int(_ride.start)), "MutedLabel")
	if pending.note:
		UI.status(content, pending.note, "ok")
	var numbers := GridContainer.new()  # four big numbers, each on its own tile
	numbers.columns = 2 if compact else 4
	numbers.add_theme_constant_override("h_separation", 10)
	numbers.add_theme_constant_override("v_separation", 10)
	content.add_child(numbers)
	var unit_distance := Profile.format_distance(s.distance).split(" ")
	var size := "MetricLabel" if compact else "FocalLabel"
	for big in [["Distance", unit_distance[1], unit_distance[0]], ["Moving time", "", RiderProfile.format_duration(s.moving_time)],
			["Average power", "W", UI.num(s.avg_power)], ["Training load", "TSS", UI.num(s.tss)]]:
		var tile := UI.card(numbers)
		tile.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
		UI.metric(tile, big[0], big[1], size).set_value(big[2])
	var cookies := RideRewards.count(s.distance)
	if cookies >= 1:
		UI.label(content, tr("1 cookie earned") if cookies == 1 else tr("%d cookies earned") % cookies)
	var estimate := RideMetrics.ramp_ftp(_ride)
	if estimate:
		_ftp_card(UI.card(content), estimate)
	var more := FoldableContainer.new()
	more.title = "More numbers"
	more.folded = true
	content.add_child(more)
	var details := UI.label(more, tr("NP %s W · IF %s · max %s W · avg cadence %s rpm · avg heart rate %s bpm · %s elapsed") % [
		UI.num(s.np), UI.num(s.if, "%.2f"), UI.num(s.max_power), UI.num(s.avg_cadence), UI.num(s.avg_hr),
		RiderProfile.format_duration(s.elapsed_time)], "MutedLabel")
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var chart := UI.card(content)
	UI.section(chart, "Power and heart rate")
	var strip := PowerStrip.new()
	strip.window_s = 0
	strip.ftp = int(_ride.ftp)
	strip.custom_minimum_size.y = 140
	strip.power = _ride.samples.power
	strip.target = RideMetrics.target_watts(_ride)
	strip.hr = _ride.samples.hr
	chart.add_child(strip)
	var columns := HFlowContainer.new()  # zones wrap under laps when the window or a language is too narrow
	columns.add_theme_constant_override("h_separation", 14)
	columns.add_theme_constant_override("v_separation", 14)
	content.add_child(columns)
	_laps(UI.card(columns))
	_zones(UI.card(columns))
	for card in columns.get_children():
		card.size_flags_horizontal = SIZE_EXPAND_FILL
	_message = UI.error_label(page)
	var actions := HFlowContainer.new()  # the rarer actions wrap above the footer on narrow windows
	actions.alignment = FlowContainer.ALIGNMENT_END
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	page.add_child(actions)
	if _mode == "demo":  # a demo is never saved
		UI.footer(page, _discard, "Done", _discard)
		return
	var discard := func(): UI.confirm(self, "Discard this ride? It will not be saved.", "Discard", _discard)
	if _mode == "after_ride":
		UI.button(actions, "Discard", discard)
	else:
		UI.button(actions, "Delete", func(): UI.confirm(self, "Delete this ride?", "Delete", _delete))
	if ActivityExport.is_supported():
		UI.button(actions, "Share", func(): RideCard.open_share(self, _ride, _show))
		UI.button(actions, "Export .fit", func(): ActivityExport.deliver(_ride, self, _show))
		if GpxWriter.has_positions(_ride):
			UI.button(actions, "Export .gpx", func(): ActivityExport.deliver(_ride, self, _show, "gpx"))
	if _mode == "after_ride":  # Back or Esc never drops a fresh ride: it asks first
		UI.footer(page, discard, "Save", _save)
	else:
		UI.footer(page, UI.go.bind(get_tree(), "history_screen"))


## Ramp test result: the estimate, how it was worked out, the change from the profile FTP, and Use as FTP.
func _ftp_card(card: VBoxContainer, estimate: int) -> void:
	var current: int = Profile.data.ftp_w
	UI.section(card, tr("Estimated FTP %d W") % estimate)
	UI.label(card, tr("75 %% of your best minute (%d W)") % roundi(RideMetrics.best_average(_ride.samples.power, 60)), "MutedLabel")
	UI.label(card, tr("%+d W from your current FTP (%d W)") % [estimate - current, current], "MutedLabel")
	var use := UI.button(card, "Use as FTP", func(): pass)
	use.size_flags_horizontal = SIZE_SHRINK_BEGIN
	use.pressed.connect(func():
		var err := Profile.set_value("ftp_w", estimate)
		if err:
			_message.text = err
			return
		use.queue_free()
		UI.status(card, tr("FTP set to %d W") % estimate, "ok"))


func _laps(card: VBoxContainer) -> void:
	UI.section(card, "Laps")
	var laps: Array = _ride.lap_summaries
	var best := RideMetrics.best_lap(laps)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 16)
	card.add_child(grid)
	for heading in ["Lap", "Time", "Distance", "Power", "HR", ""]:
		UI.label(grid, heading, "MutedLabel")
	for i in laps.size():
		var lap: Dictionary = laps[i]
		UI.label(grid, str(i + 1))
		UI.label(grid, RiderProfile.format_duration(lap.moving_time))
		UI.label(grid, Profile.format_distance(lap.distance))
		UI.label(grid, UI.num(lap.avg_power) + " W")
		UI.label(grid, UI.num(lap.avg_hr))
		UI.status(grid, "Best" if i == best else "", "ok")


func _zones(card: VBoxContainer) -> void:
	UI.section(card, "Time in zones")
	var zones := RideMetrics.time_in_zones(_ride.samples.power, int(_ride.ftp))
	var total := maxi(zones.reduce(func(a, b): return a + b, 0), 1)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	card.add_child(grid)
	for z in 7:
		UI.label(grid, "Z%d %s" % [z + 1, tr(ZONE_NAMES[z])], "MutedLabel")
		var bar := ColorRect.new()
		bar.color = WorkoutGraph.zone_colour([40.0, 65.0, 83.0, 98.0, 113.0, 135.0, 170.0][z])
		bar.custom_minimum_size = Vector2(maxf(2.0, 160.0 * zones[z] / total), 12)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(160, 18)
		holder.add_child(bar)
		bar.position.y = 3
		grid.add_child(holder)
		UI.label(grid, RiderProfile.format_duration(zones[z]))
		UI.label(grid, "%d %%" % roundi(100.0 * zones[z] / total), "MutedLabel")


func _show(text: String) -> void:
	_message.text = text


func _save() -> void:
	var err := RideHistory.save(_ride)
	if err != OK:
		_message.text = tr("Could not save the ride: %s") % error_string(err)
		return
	Recorder.discard_current()
	UI.go(get_tree(), "history_screen")


func _discard() -> void:
	Recorder.discard_current()
	Demo.active = false
	UI.go(get_tree(), "main_menu")


func _delete() -> void:
	var err := RideHistory.delete(_ride.id)
	if err != OK:
		_message.text = tr("Could not delete the ride: %s") % error_string(err)
		return
	UI.go(get_tree(), "history_screen")
