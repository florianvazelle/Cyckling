extends Control
## The ride HUD: metrics card, controls and mode card, banner, lap card, chart strip, and the finish card.
## Always shown over the 3D world: a route, or the generated road for indoor rides and workouts.

signal camera_pressed
signal time_of_day_changed
## A new best lap; the free ride world celebrates it.
signal success

const FINISH_HOLD_S := 1.0
## Seconds without input before the controls fade out while the ride records.
const HIDE_AFTER_S := 4.0
const TIME_NAMES := {"morning": "Morning", "golden": "Golden hour", "night": "Night"}

var _workout: Dictionary = WorkoutLibrary.selected
var _route: Route = RouteLibrary.selected
var _player: WorkoutPlayer
# metrics
var _power: UI.Metric
var _speed: UI.Metric
var _cadence: UI.Metric
var _hr: UI.Metric
var _power_target: Label
var _time: UI.Metric
var _distance: UI.Metric
var _tile: StyleBoxFlat  # the power tile's own style: its fill is the zone colour
var _tile_ink: Control  # the tile's text, dark or light by the fill
var _tile_fill := Color.TRANSPARENT  # the fill the tile last moved to; it tweens only when this changes
var _gauge: ZoneGauge
var _trainer_name: Label  # the trainer card's first line: the trainer and its state
var _status_row: Control  # that line, shown only with no trainer; small windows move it to the controls card
var _effort_value: Label  # the simulated rider's cadence, in rpm
# controls
var _reconnect: Button
var _pause: Button
var _lap: Button
var _finish: Button
var _finish_fill: Panel  # grows across Finish while it is held
var _finish_tween: Tween
var _finish_gap: Control  # keeps Finish away from Lap; hidden with Finish so Back isn't indented
var _back: Button
var _erg: CheckButton
var _effort_row: Control
var _pair_row: Control  # the trainer-side − + pair: gear, intensity, ERG target or level
var _pair_caption: Label
var _pair_value: Label
var _pair_unit: Label
var _ladder: Control  # every gear as a bar, the one in use lit
var _trainer_holder: Control  # the trainer card at the bottom right, empty in small windows
var _trainer_stack: VBoxContainer  # its content, which small windows move to the "More" card
var _trainer_head: Control  # the status line and the ERG switch
var _times: Control  # time of day, chosen while the ride waits for the first pedal stroke
var _times_row: Control  # centres the time of day card under the top row
var _on_feel: Label
# context
var _banner: Label
var _banner_next: Label  # the workout's next block, under the current one
var _block_bar: ProgressBar  # how much of the workout block has passed, in its zone colour
var _grade: GradeReadout  # in the lap card, for free and route rides; workouts have none
var _banner_panel: Control
var _banner_row: Control  # small windows: the banner's own card under the top row
var _banner_slot: Control  # large windows: the banner's place in the metrics card, under the numbers
var _route_profile: ElevationProfile
var _lap_label: Label
var _lap_time: Label
var _lap_best: Label
var _laps_seen := -1  # lap count and best lap last frame, to pop them when they change
var _best_seen := -1
var _pulse_left := 0  # the last 3-2-1 second pulsed before an interval change
var _route_left: Label
var _route_map: RouteMap
var _climb_profile: ElevationProfile  # takes the route profile's place in the banner while on a climb
var _climbing := false
var _summit_card: Control
var _summit_text: Label
var _sprint_card: Control
var _sprint_text: Label
var _sprint_result_card: Control
var _sprint_result_text: Label
var _workout_graph: WorkoutGraph
var _power_strip: PowerStrip
var _message: Label
var _fps: Label
var _help: Button
var _keys_card: Control
var _offer_card: Control
var _top: HBoxContainer
var _workout_start := 0  # sample index where the workout began
var _compact := false
# controls that fade out while riding, each in a holder that keeps its place so nothing else moves
var _hideable: Array[Control] = []
var _controls_hidden := false
var _idle_s := 0.0
# small windows (UI.is_compact): the controls float in _overlay and the rarer ones move to the "More" card
var _layout_compact := false
var _page: VBoxContainer
var _overlay: VBoxContainer
var _debug_label: Label  # the F3 debug view: virtual shifting, what the trainer was last told, which trainer
var _overlay_top: Control  # spacers that keep the floating controls below the top row and the message above the bottom
var _overlay_bottom: Control
var _controls_holder: Container
var _controls_stack: VBoxContainer
var _buttons_row: HBoxContainer  # Pause, Lap, Finish or Back
var _compact_row: HBoxContainer  # "More", then Camera, Settings and "?" when compact
var _more_card: Control
var _view_holder: Container  # Camera, Settings and "?": bare at the top right in large windows
var _bottom_row: HBoxContainer
var _strip: Control
var _message_box: Control
var _banner_column: VBoxContainer  # route banner, compact: the text above a thinner profile
var _swallow_until := 0  # msec: the press that revealed the controls must not also press one (touch sends two events)
var _settings: UI.Modal  # sound and graphics, open over the ride (open_settings)
var _settings_paused := false  # the ride was paused by opening them, so closing them resumes it


func _ready() -> void:
	var restoring := Recorder.state != RideRecorder.State.IDLE
	var noted: String = Recorder.ride.get("trainer", "simulated") if restoring else "simulated"
	if Trainer.trainer == null:
		if noted == "simulated" or not Trainer.bluetooth_available():
			Trainer.use_simulated()
		elif not Trainer.backend.picks_device and noted == Trainer.remembered.get("trainer", {}).get("id"):
			Trainer.scan("trainer")  # the remembered trainer connects as soon as it is found
	if Demo.active and Trainer.trainer is SimulatedTrainer:  # pedals on its own, so the ride starts by itself
		Demo.start_rider(Trainer, Profile.data.ftp_w)
	Audio.play_music("ride")
	UI.apply_to(get_tree())
	theme = UI.theme()  # in a free ride this HUD sits in a CanvasLayer, which the window theme doesn't reach
	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	page.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(page)
	_page = page
	_top = UI.row(page, 16)  # the ride controls, the metrics card, then Camera, Settings and "?"
	var left := UI.row(_top, 0)
	_build_metrics(_top)
	var right := UI.row(_top, 0)
	right.alignment = BoxContainer.ALIGNMENT_END
	for side in [left, right]:  # equal sides keep the metrics card centred
		side.size_flags_horizontal = SIZE_EXPAND_FILL
		side.mouse_filter = MOUSE_FILTER_IGNORE
	_build_controls(left)
	_view_holder = _holder(right)
	var view_buttons := UI.row(_view_holder, 8)  # bare buttons over the world, no card
	UI.icon_button(view_buttons, "camera", "Camera", camera_pressed.emit)
	UI.icon_button(view_buttons, "settings", "Settings", open_settings)
	_help = UI.icon_button(view_buttons, "help", "Keys", _toggle_keys)
	_help.visible = not DisplayServer.is_touchscreen_available()
	_banner_row = CenterContainer.new()
	page.add_child(_banner_row)
	_banner_panel = UI.card(_banner_row, true)
	_banner_panel.get_parent().visible = false  # fades in once it has something to say
	_banner = UI.label(_banner_panel, "")
	_banner_next = UI.label(_banner_panel, "", "MutedLabel")
	if _workout:
		_block_bar = ProgressBar.new()
		_block_bar.show_percentage = false
		_block_bar.custom_minimum_size.y = 8
		_block_bar.mouse_filter = MOUSE_FILTER_IGNORE
		_block_bar.add_theme_stylebox_override("background", UI.box(UI.C.raised, UI.NONE, 4, 0))
		_block_bar.add_theme_stylebox_override("fill", UI.box(UI.C.raised, UI.NONE, 4, 0))
		_block_bar.visible = false
		_banner_panel.add_child(_block_bar)
	if _route:
		var profile_row := UI.row(_banner_panel, 12)
		_banner_column = VBoxContainer.new()
		_banner_column.size_flags_vertical = SIZE_SHRINK_CENTER
		profile_row.add_child(_banner_column)
		_route_profile = ElevationProfile.new()
		_route_profile.route = _route
		_route_profile.custom_minimum_size = Vector2(420, 54)
		_banner_column.add_child(_route_profile)
		_climb_profile = ElevationProfile.new()
		_climb_profile.route = _route
		_climb_profile.by_grade = true
		_climb_profile.visible = false
		_banner_column.add_child(_climb_profile)
	_build_times(page)
	var climb_row := CenterContainer.new()
	page.add_child(climb_row)
	var climb_cards := UI.row(climb_row, 16)  # summit and sprint cards
	_summit_card = UI.card(climb_cards, true)
	UI.label(_summit_card, "Summit", "SectionLabel")
	_summit_text = UI.label(_summit_card, "")
	_summit_card.get_parent().visible = false
	_sprint_card = UI.card(climb_cards, true)
	_sprint_text = UI.label(_sprint_card, "")
	_sprint_card.get_parent().visible = false
	_sprint_result_card = UI.card(climb_cards, true)
	UI.label(_sprint_result_card, "Sprint", "SectionLabel")
	_sprint_result_text = UI.label(_sprint_result_card, "")
	_sprint_result_card.get_parent().visible = false
	var middle := Control.new()
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(middle)
	var bottom_row := UI.row(page, 16)
	_bottom_row = bottom_row
	var lap_card := UI.card(bottom_row, true)
	lap_card.get_parent().size_flags_vertical = SIZE_SHRINK_END  # sits on the chart, like the controls beside it
	var lap_row := UI.row(lap_card)  # lap times, then the route map beside them
	var lap := VBoxContainer.new()
	lap_row.add_child(lap)
	_lap_label = UI.label(lap, tr("Lap %d") % 1, "SectionLabel")
	_lap_time = UI.label(lap, "0:00", "HudLineLabel")
	_lap_best = UI.label(lap, tr("best %s") % "–", "MutedLabel")
	if _route:
		_route_left = UI.label(lap, "")
		_route_map = RouteMap.new()
		_route_map.route = _route
		lap_row.add_child(_route_map)
	if _workout.is_empty():  # free and route rides; a workout's lap card keeps to the laps
		_grade = GradeReadout.new()
		lap.add_child(_grade)
	var message_box := CenterContainer.new()
	message_box.size_flags_horizontal = SIZE_EXPAND_FILL
	message_box.mouse_filter = MOUSE_FILTER_IGNORE
	bottom_row.add_child(message_box)
	_message_box = message_box
	_message = UI.label(message_box, "", "WarnLabel")
	_message.visible = false
	_build_trainer(bottom_row)
	var strip := UI.card(page, true)
	_strip = strip.get_parent()
	_strip.size_flags_horizontal = SIZE_EXPAND_FILL
	if _workout:
		_workout_graph = WorkoutGraph.new()
		_workout_graph.ftp = Profile.data.ftp_w
		_workout_graph.segments = _workout.segments
		_workout_graph.hr_range = HudFormat.hr_range(Profile.data.max_hr)
		strip.add_child(_workout_graph)
	else:
		_power_strip = PowerStrip.new()
		_power_strip.ftp = Profile.data.ftp_w
		_power_strip.hr_range = HudFormat.hr_range(Profile.data.max_hr)
		strip.add_child(_power_strip)
	_build_floating()
	_build_overlays()
	_build_debug()
	Recorder.state_changed.connect(_update_buttons)
	Trainer.message.connect(_say)
	Trainer.control_pressed.connect(_on_control)
	Trainer.devices_changed.connect(_update_buttons)
	get_viewport().size_changed.connect(_fit)
	_relayout(false)  # puts the banner in the metrics card; _fit then moves things again for small windows
	_fit()
	_update_buttons()
	if restoring and _workout:
		_start_workout(Recorder.ride.get("workout", {}))


## A box that keeps its child's place while the child is hidden (see _set_controls_hidden).
func _holder(parent: Control) -> Container:
	var holder := MarginContainer.new()
	holder.size_flags_vertical = SIZE_SHRINK_BEGIN
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	_hideable.append(holder)
	return holder


func _spacer(parent: Control) -> Control:
	var s := Control.new()
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(s)
	return s


## The ride controls at the top left: Pause, Lap and Finish while riding, Back before it starts.
func _build_controls(parent: Control) -> void:
	_controls_holder = _holder(parent)
	var stack := UI.card(_controls_holder, true)
	_controls_stack = stack
	var buttons := UI.row(stack, 8)
	_buttons_row = buttons
	_pause = UI.button(buttons, "Pause", _toggle_pause, "pause")
	_lap = UI.button(buttons, "Lap", Recorder.lap, "flag")
	_finish_gap = VSeparator.new()  # Finish stands apart from Lap, so a hurried lap press can't land on it
	_finish_gap.custom_minimum_size.x = 16
	buttons.add_child(_finish_gap)
	_finish = UI.button(buttons, "Finish", func(): pass, "stop")  # finishing needs a hold: _finish_down and _finish_up
	_finish.button_down.connect(_finish_down)
	_finish.button_up.connect(_finish_up)
	_finish_fill = Panel.new()
	_finish_fill.add_theme_stylebox_override("panel", UI.box(Color(UI.C.error, 0.35)))
	_finish_fill.mouse_filter = MOUSE_FILTER_IGNORE
	_finish.add_child(_finish_fill)
	_back = UI.button(buttons, "Back", UI.go.bind(get_tree(), "main_menu"), "back")
	for button in [_pause, _lap, _finish, _back]:  # as narrow as their words, so the top row fits 1280 px
		button.theme_type_variation = "StopButton" if button == _finish else "HudButton"
		button.custom_minimum_size.x = 0
	_compact_row = UI.row(stack, 8)
	UI.button(_compact_row, "More", _toggle_more)
	_compact_row.visible = false


## The time of day card, centred under the top row while the ride waits for the first pedal stroke.
func _build_times(parent: Control) -> void:
	var center := CenterContainer.new()
	center.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(center)
	_times_row = center
	_times = UI.card(center, true)
	var head := UI.row(_times, 24)
	UI.label(head, "Time of day").size_flags_horizontal = SIZE_EXPAND_FILL
	UI.label(head, "Pick before you start · hides when you pedal", "MutedLabel").size_flags_vertical = SIZE_SHRINK_CENTER
	var chip_row := UI.row(_times, 8)
	var chips := {}
	for time in RiderProfile.TIMES_OF_DAY:
		chips[time] = UI.chip(chip_row, TIME_NAMES[time], Profile.data.time_of_day == time, func(_on):
				for other in chips:
					chips[other].set_pressed_no_signal(other == time)
				Profile.set_value("time_of_day", time)
				time_of_day_changed.emit())


## The trainer card at the bottom right: the trainer and the ERG switch, the trainer-side setting in big numbers
## with its − + and, for gears, a bar per gear; Skip and +1 min in a workout; the simulated rider's effort.
func _build_trainer(parent: Control) -> void:
	_trainer_stack = UI.card(parent, true)
	_trainer_stack.custom_minimum_size.x = 260
	_trainer_holder = _trainer_stack.get_parent()
	_trainer_holder.size_flags_vertical = SIZE_SHRINK_END  # sits on the chart, like the lap card
	_trainer_head = UI.row(_trainer_stack, 8)
	_status_row = UI.row(_trainer_head, 8)
	_status_row.size_flags_horizontal = SIZE_EXPAND_FILL
	_trainer_name = UI.label(_status_row, "", "MutedLabel")
	_trainer_name.size_flags_vertical = SIZE_SHRINK_CENTER
	_reconnect = UI.primary_button(_status_row, "Reconnect", Trainer.scan.bind("trainer"))
	if _workout and Trainer.trainer and Trainer.trainer.controllable:
		_erg = CheckButton.new()
		_erg.text = "ERG"
		_erg.focus_mode = FOCUS_NONE
		_erg.button_pressed = true  # every workout starts in ERG
		_erg.toggled.connect(func(on):  # off: the road grade and gears set the resistance
			if _player:
				_player.set_erg(on))
		_trainer_head.add_child(_erg)
	_pair_row = VBoxContainer.new()
	_trainer_stack.add_child(_pair_row)
	if _erg:
		_pair_row.add_child(HSeparator.new())  # under the ERG switch, the only head line a connected trainer shows
	_pair_caption = UI.label(_pair_row, "")
	var line := UI.row(_pair_row, 8)
	_pair_value = UI.label(line, "", "FocalLabel")
	_pair_unit = UI.label(line, "", "HudLineLabel")
	_pair_unit.self_modulate = UI.C.muted
	_pair_unit.size_flags_horizontal = SIZE_EXPAND_FILL
	_pair_unit.size_flags_vertical = SIZE_SHRINK_END
	UI.align_unit.call_deferred(_pair_value, _pair_unit)
	var steps := VBoxContainer.new()
	steps.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(steps)
	UI.square_button(steps, "+", _trainer_side.bind(1))
	UI.square_button(steps, "−", _trainer_side.bind(-1))
	_ladder = Control.new()
	_ladder.custom_minimum_size.y = 22
	_ladder.mouse_filter = MOUSE_FILTER_IGNORE
	_ladder.draw.connect(_draw_ladder)
	_pair_row.add_child(_ladder)
	if _workout:
		var adjust := UI.row(_trainer_stack, 8)
		UI.button(adjust, "Skip", func():
			if _player:
				_player.skip()
				_note_workout())
		UI.button(adjust, "+1 min", func():
			if _player:
				_player.extend()
				_workout_graph.segments = _player.segments
				_note_workout())
	var effort := VBoxContainer.new()
	effort.visible = Trainer.trainer is SimulatedTrainer
	_trainer_stack.add_child(effort)
	effort.add_child(HSeparator.new())
	_effort_row = UI.row(effort, 8)
	var caption := UI.label(_effort_row, "Your effort")
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	var reading := UI.row(_effort_row, 4)
	reading.size_flags_vertical = SIZE_SHRINK_CENTER
	_effort_value = UI.label(reading, "", "HudLineLabel")
	var rpm := UI.label(reading, "rpm", "MutedLabel")
	rpm.size_flags_vertical = SIZE_SHRINK_END
	UI.align_unit.call_deferred(_effort_value, rpm)
	UI.square_button(_effort_row, "−", _effort.bind(-SimulatedTrainer.EFFORT_STEP))
	UI.square_button(_effort_row, "+", _effort.bind(SimulatedTrainer.EFFORT_STEP))


## A bar per virtual gear, taller as the gears get harder: the gears below the one in use lit, that one white.
func _draw_ladder() -> void:
	var count := TrainerService.GEARS
	var step := _ladder.size.x / count
	for g in range(1, count + 1):
		var h := _ladder.size.y * lerpf(0.45, 1.0, (g - 1) / float(count - 1))
		var fill: Color = UI.C.text if g == Trainer.gear else (UI.C.border.lightened(0.35) if g < Trainer.gear else UI.C.border)
		_ladder.draw_rect(Rect2((g - 1) * step, _ladder.size.y - h, step - 3, h), fill)


## The metrics bar: the zone-coloured power tile with its gauge, then a cell per number with its icon.
func _build_metrics(parent: Control) -> void:
	var card := UI.card(parent, true)
	var numbers := UI.row(card, 10)
	var tile_column := VBoxContainer.new()  # the tile, then the gauge under it, off the zone colour so every zone shows
	tile_column.add_theme_constant_override("separation", 6)
	numbers.add_child(tile_column)
	var tile := PanelContainer.new()
	_tile = UI.box(UI.C.raised, UI.NONE, 6, 6)
	_tile.content_margin_left = 8
	_tile.content_margin_right = 8
	tile.add_theme_stylebox_override("panel", _tile)
	tile_column.add_child(tile)
	_tile_ink = VBoxContainer.new()
	tile.add_child(_tile_ink)
	_power = UI.metric(_tile_ink, "Power", "W", "FocalLabel", "bolt", UI.C.text)
	_power.sub.visible = true
	_power_target = UI.label(_power.value.get_parent(), "", "MetricLabel")  # "/ 180 W" during a workout block
	_power_target.self_modulate = Color(1, 1, 1, 0.7)  # dimmer than the power, in whichever ink the tile uses
	_power_target.size_flags_vertical = SIZE_SHRINK_END
	_power_target.visible = false
	_gauge = ZoneGauge.new()
	tile_column.add_child(_gauge)
	_banner_slot = VBoxContainer.new()  # the numbers, then the route or workout banner in large windows
	_banner_slot.add_theme_constant_override("separation", 10)
	numbers.add_child(_banner_slot)
	var cells := UI.row(_banner_slot, 10)
	_speed = UI.metric(cells, "Speed", "km/h", "MetricLabel", "speed", UI.C.text)
	_cadence = UI.metric(cells, "Cadence", "rpm", "MetricLabel", "cadence", UI.C.text)
	_hr = UI.metric(cells, "Heart rate", "bpm", "MetricLabel", "heart", UI.C.error)
	_hr.value.get_parent().get_parent().visible = false  # fades in once a heart rate arrives
	_time = UI.metric(cells, "Time", "", "HudLineLabel", "clock", UI.C.text)  # secondary: smaller numbers
	_distance = UI.metric(cells, "Distance", "km", "HudLineLabel", "distance", UI.C.text)
	_on_feel = UI.status(card, "On feel", "warn")
	_on_feel.visible = false
	_fps = UI.label(card, "", "MutedLabel")
	_fps.visible = Graphics.settings.fps_counter


## Compact layout for small windows: no info card, shorter chart. Power keeps its focal size unless the window
## is narrow, so short but wide windows still show one number above the rest.
func _fit() -> void:
	var window := get_viewport().get_visible_rect().size
	var compact := UI.is_compact(window)
	_compact = compact
	_power.value.theme_type_variation = "MetricLabel" if window.x < UI.COMPACT_WIDTH else "FocalLabel"
	_power_target.theme_type_variation = "HudLineLabel"  # small, so a workout's tile leaves the top row room
	if _power.value.is_inside_tree():
		UI.align_unit(_power.value, _power.unit)
		UI.align_unit(_power.value, _power_target)
	for cell in [_power, _speed, _cadence, _hr, _time, _distance]:  # small windows: the icons name the cells
		cell.caption.visible = not compact
		if cell != _power:
			cell.caption.get_parent().get_child(0).visible = compact
		# small windows draw at SMALL_WINDOW_SCALE, so 13 there is ~17 px and keeps the top row inside 593 px
		for small in [cell.unit, cell.sub]:
			if compact:
				small.add_theme_font_size_override("font_size", 13)
			else:
				small.remove_theme_font_size_override("font_size")
		if cell in [_speed, _cadence, _hr]:
			cell.value.theme_type_variation = "HudLineLabel" if compact else "MetricLabel"
			if cell.value.is_inside_tree():
				UI.align_unit(cell.value, cell.unit)
	if compact != _layout_compact:
		_relayout(compact)
	_status_row.visible = Trainer.trainer == null  # a connected trainer is named in the F3 debug view
	_lap_best.visible = not compact
	if _grade:
		_grade.set_compact(compact)
	_lap_time.visible = not compact
	_banner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if compact else TextServer.OVERRUN_NO_TRIMMING
	for line in [_banner, _banner_next]:  # large: wraps at the numbers' width rather than widening the metrics card
		line.autowrap_mode = TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	_banner.custom_minimum_size.x = window.x - 92 if compact and _route == null else 0.0  # margins and panel padding
	var chart_height := 56.0 if compact else 110.0
	if _route_map:
		_route_map.custom_minimum_size = Vector2(90, 56) if compact else Vector2(120, 90)
	if _route_profile:
		_route_profile.custom_minimum_size = Vector2(300, 30) if compact else Vector2(220, 40)
		_climb_profile.custom_minimum_size = _route_profile.custom_minimum_size  # the banner keeps its height on a climb
	var chart_width := 200.0 if compact else 300.0  # small windows: the chart shares its row with the lap card
	if _workout_graph:
		_workout_graph.custom_minimum_size = Vector2(chart_width, chart_height)
	if _power_strip:
		_power_strip.custom_minimum_size = Vector2(chart_width, chart_height * 0.7)


## Moves the controls, Camera and "?", the time of day, the trainer card, the message, the chart and the route
## banner between the large and the small layout. Nodes move rather than being built twice, so their callbacks
## and state stay as they are.
func _relayout(compact: bool) -> void:
	_layout_compact = compact
	_more_card.get_parent().hide()
	if _controls_hidden:
		_set_controls_hidden(false)
	for holder in _hideable:
		holder.custom_minimum_size = Vector2.ZERO
	_compact_row.visible = compact
	_trainer_holder.visible = not compact
	var banner_card := _banner_panel.get_parent()
	if compact:
		_controls_holder.reparent(_overlay, false)
		_overlay.move_child(_controls_holder, 1)
		_status_row.reparent(_controls_stack, false)
		_controls_stack.move_child(_status_row, 0)
		_times.reparent(_more_card, false)
		_more_card.move_child(_times, 0)
		_trainer_stack.reparent(_more_card, false)
		_more_card.move_child(_trainer_stack, 1)
		_view_holder.reparent(_compact_row, false)
		_controls_stack.get_parent().remove_theme_stylebox_override("panel")  # floating mid-screen, it needs its card
		_message_box.reparent(_overlay, false)
		_overlay.move_child(_message_box, _overlay.get_child_count() - 2)
		_strip.reparent(_bottom_row, false)
		banner_card.reparent(_banner_row, false)
		banner_card.theme_type_variation = "HudPanel"
		if _banner_column:
			_banner.reparent(_banner_column, false)
			_banner_column.move_child(_banner, 0)
	else:
		_controls_holder.reparent(_top.get_child(0), false)
		_status_row.reparent(_trainer_head, false)
		_trainer_head.move_child(_status_row, 0)
		_times.reparent(_times_row.get_child(0), false)
		_trainer_stack.reparent(_trainer_holder, false)
		_view_holder.reparent(_top.get_child(2), false)
		_controls_stack.get_parent().add_theme_stylebox_override("panel", StyleBoxEmpty.new())  # bare buttons top left
		_message_box.reparent(_bottom_row, false)
		_bottom_row.move_child(_message_box, 1)
		_strip.reparent(_page, false)
		banner_card.reparent(_banner_slot, false)
		banner_card.theme_type_variation = "HudInset"
		if _banner_column:
			_banner.reparent(_banner_panel, false)
			_banner_panel.move_child(_banner, 0)
	_update_buttons()


## The floating layer: the time of day below the top row; in small windows also the controls below it and the
## message above the bottom row.
func _build_floating() -> void:
	_overlay = VBoxContainer.new()
	_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_overlay_top = Control.new()
	_overlay_top.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.add_child(_overlay_top)
	_times_row.reparent(_overlay, false)  # floats under the top row: in the page it pushed the chart off short windows
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.add_child(gap)
	_overlay_bottom = Control.new()
	_overlay_bottom.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.add_child(_overlay_bottom)
	_top.resized.connect(_place_floating)
	_bottom_row.resized.connect(_place_floating)


func _place_floating() -> void:
	_overlay_top.custom_minimum_size.y = _top.size.y + 8
	_overlay_bottom.custom_minimum_size.y = _bottom_row.size.y + 8


func _toggle_more() -> void:
	_more_card.get_parent().visible = not _more_card.get_parent().visible


## Fades the controls out after HIDE_AFTER_S without input while recording; shows them in any other state.
func _auto_hide(delta: float) -> void:
	var may_hide: bool = Recorder.state == RideRecorder.State.RECORDING and not _keys_card.visible \
		and not _more_card.get_parent().visible and not _offer_card.get_parent().visible and not (_finish_tween and _finish_tween.is_running())
	_idle_s = _idle_s + delta if may_hide else 0.0
	if _idle_s >= HIDE_AFTER_S and not _controls_hidden:
		_set_controls_hidden(true)
	elif not may_hide and _controls_hidden:
		_set_controls_hidden(false)


## Any input restarts the countdown; returns true when the controls were hidden and are now back.
func _reveal() -> bool:
	_idle_s = 0.0
	if not _controls_hidden:
		return false
	_set_controls_hidden(false)
	return true


func _set_controls_hidden(hidden: bool) -> void:
	_controls_hidden = hidden
	for holder in _hideable:
		var child: Control = holder.get_child(0)
		if hidden:
			holder.custom_minimum_size = holder.size
			var fade := create_tween()
			fade.tween_property(child, "modulate:a", 0.0, 0.2)
			fade.tween_callback(func(): child.visible = not _controls_hidden)
		else:
			holder.custom_minimum_size = Vector2.ZERO
			child.visible = true
			create_tween().tween_property(child, "modulate:a", 1.0, 0.15)


func _process(_delta: float) -> void:
	var v := Trainer.live_values()
	if _debug_label.is_visible_in_tree():
		_debug_label.text = HudFormat.shifting_line(Trainer.gears_off_reason(), Trainer.gear) + "\n" \
			+ HudFormat.trainer_command(Trainer._last_sent, Trainer.Mode.keys()[Trainer.mode], Trainer.road_grade) \
			+ "\n" + _trainer_name.text
	if Recorder.state == RideRecorder.State.IDLE and RideRecorder.is_pedalling(v) and _settings == null:
		_on_start()
	var s: Dictionary = Recorder.ride.get("samples", {})
	var moving: int = s.get("t", []).size()
	var speed = Recorder.latest.get("speed", v.speed)  # a free ride replaces the trainer's speed with its physics
	_power.set_value(UI.num(v.power))
	_colour_tile(v.power)
	var free: bool = _player != null and not _player.done and _player.current().get("free", false)
	var on_feel: bool = _player != null and not _player.done and WorkoutPlayer.is_on_feel(_player.current())  # free blocks too
	_on_feel.visible = on_feel and not free  # the chip marks short sprints only
	if _erg and _player:  # a free ride block has no target: ERG shows off and locked, then the rider's choice again
		_erg.disabled = free
		_erg.set_pressed_no_signal(_player.erg and not free)
	_power.sub.text = tr("Ride by effort") if on_feel else HudFormat.power_subline(v.power, Profile.data.ftp_w, Profile.data.weight_kg)
	var speed_text := Profile.format_speed(speed if speed != null else 0.0).split(" ")
	_speed.set_value("–" if speed == null else speed_text[0])
	_speed.unit.text = speed_text[1]
	_cadence.set_value(UI.num(v.cadence))
	_hr.set_value(UI.num(v.hr))
	if v.hr != null and not _hr.value.get_parent().get_parent().visible:
		UI.fade_visible(_hr.value.get_parent().get_parent(), true)  # stays once shown, so a strap dropout doesn't shift the bar
	_power_target.visible = _player != null and not _player.done and not on_feel
	_power.unit.visible = not _power_target.visible  # "176 / 180 W" rather than "176 W / 180 W"
	if _power_target.visible:
		_power_target.text = "/ %d W" % _player.current_target()
	_time.set_value(RiderProfile.format_duration(moving))
	var distance_text := Profile.format_distance(s.distance.back() if moving else 0.0).split(" ")
	_distance.set_value(distance_text[0])
	_distance.unit.text = distance_text[1]
	var kind := _trainer_kind()
	_pair_row.visible = kind != ""
	var parts := HudFormat.adjust_parts(kind, {"gear": Trainer.gear, "intensity": _player.offset if _player else 0.0}.get(kind, 0))
	_pair_caption.text = parts[0]
	_pair_value.text = parts[1]
	_pair_unit.text = parts[2]
	_ladder.visible = kind == "gear"
	_ladder.queue_redraw()
	if Trainer.trainer is SimulatedTrainer:
		_effort_value.text = str(Trainer.trainer.effort)
	var laps := HudFormat.lap_times(Recorder.ride.get("laps", [0]), moving)
	_lap_label.text = tr("Lap %d") % laps.lap
	_lap_time.text = HudFormat.mmss(laps.time)
	if _compact:  # one line, so a route's lap card stays as short as the chart beside it
		_lap_label.text += " · " + _lap_time.text
	_lap_best.text = tr("best %s") % (HudFormat.mmss(laps.best) if laps.best >= 0 else "–")
	if _laps_seen >= 0 and laps.lap != _laps_seen:
		pop(_lap_label)
		if _best_seen >= 0 and laps.best < _best_seen:
			pop(_lap_best)
			success.emit()
	_laps_seen = laps.lap
	_best_seen = laps.best
	var left := _player.block_time_left() if _player and not _player.done else 0
	if left in [1, 2, 3] and left != _pulse_left:
		pop(_power_target, 1.15)
	_pulse_left = left
	if _power_strip:
		_power_strip.hr = s.get("hr", [])
		_power_strip.power = s.get("power", [])
	if _workout_graph and _player:
		_workout_graph.hr = s.get("hr", []).slice(_workout_start)
		_workout_graph.power = s.get("power", []).slice(_workout_start)
		_workout_graph.position_s = _player.elapsed
	var shown := _banner.text
	_banner_next.text = ""
	if _prompt():
		_banner.text = _prompt()
	elif _workout:
		_update_workout_banner()
	elif _route == null:
		_banner.text = ""  # an indoor free ride has no context to show
	UI.fade_visible(_banner_panel.get_parent(), _banner.text != "")
	if _banner.text == "":
		_banner.text = shown  # the fading banner keeps its last words rather than fading out empty
	_banner_next.visible = _banner_next.text != ""
	if _block_bar:
		_block_bar.visible = _player != null and not _player.done and not _prompt()
	_fps.text = tr("%d fps") % Graphics.fps
	if GraphicsService.should_offer(Graphics.avg30(), Graphics.settings.preset, Graphics.offered):
		_offer_low_fps()
	_auto_hide(_delta)
	if Demo.active and moving >= Demo.SECONDS and Recorder.state == RideRecorder.State.RECORDING:
		finish_ride()


## The start, auto-pause or quiet-data prompt that replaces the banner, or "".
func _prompt() -> String:
	return HudFormat.ride_prompt(Recorder.state, Recorder.auto_paused, Trainer.is_quiet())


func _update_workout_banner() -> void:
	if _player == null or _player.done:
		return
	var banner := HudFormat.workout_banner(_workout.name, _player.segments, _player.index, _player.ftp, _player.offset,
		_player.block_time_left(), _player.current_target())
	_banner.text = "%s · %s" % [banner.now, banner.next] if _compact else banner.now
	_banner_next.text = "" if _compact else banner.next
	var block := _player.current()
	_block_bar.max_value = block.duration
	_block_bar.value = block.duration - _player.block_time_left()
	(_block_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = WorkoutGraph.block_colour(block)


## Colours the power tile by the zone of watts, cross-fading only when the zone changes; neutral with no power.
func _colour_tile(watts: Variant) -> void:
	var pct: Variant = null if watts == null else watts * 100.0 / Profile.data.ftp_w
	_gauge.pct = pct
	var fill: Color = UI.C.raised if pct == null else WorkoutGraph.zone_colour(pct)
	if fill == _tile_fill:
		return
	_tile_fill = fill
	var fade := UI.tween(_tile_ink).set_parallel()  # owned by the tile's text, so it dies with the HUD
	fade.tween_property(_tile, "bg_color", fill, UI.BASE)
	fade.tween_property(_tile_ink, "modulate", UI.ink_on(fill), UI.BASE)


## A new workout block: the banner text slides in and the bar flashes; with Reduce motion only its colour changes.
func _block_changed() -> void:
	pop(_power_target)
	if not UI.motion_ok(self):
		return
	UI.tween(_banner).tween_property(_banner, "position:x", _banner.position.x, UI.SLOW).from(_banner.position.x + 24.0)
	var flash := UI.tween(_block_bar)
	flash.tween_property(_block_bar, "self_modulate", Color(1.6, 1.6, 1.6), UI.FAST)
	flash.tween_property(_block_bar, "self_modulate", Color.WHITE, UI.BASE).set_ease(Tween.EASE_IN)


## Free ride: the world reports progress each frame.
func update_route(text: String, distance: float) -> void:
	if _prompt() == "" and not _climbing:
		_banner.text = text
	_route_profile.distance = distance
	_route_left.text = tr("%s left") % Profile.format_distance(_route.distance - distance)
	_route_map.distance = distance


## Free ride: the road's grade, altitude and metres climbed each frame, on a route or the generated road.
func update_grade(grade: float, ele: float, climbed: float) -> void:
	if _grade:
		_grade.show_grade(grade, ele, climbed)


## Free ride: the climb the rider is on ({start, end, gain}), shown in the route banner, or {} for the route again.
func show_climb(climb: Dictionary, distance: float, seconds: int) -> void:
	_climbing = not climb.is_empty()
	_route_profile.visible = not _climbing
	_climb_profile.visible = _climbing
	if not _climbing:
		return
	if _prompt() == "":
		_banner.text = HudFormat.climb_line(Profile.format_distance(climb.end - distance),
			_route.ele_at(climb.end) - _route.ele_at(distance), seconds)
	_climb_profile.from = climb.start
	_climb_profile.to = climb.end
	_climb_profile.distance = distance


## Free ride: the summit card for about 10 seconds, with the climb time and the best for that climb.
func show_summit(seconds: int, best: int, new_best: bool) -> void:
	_summit_text.text = tr("%s · new best!") % HudFormat.mmss(seconds) if new_best \
		else tr("%s · best %s") % [HudFormat.mmss(seconds), HudFormat.mmss(best)]
	UI.fade_visible(_summit_card.get_parent(), true)
	get_tree().create_timer(10.0).timeout.connect(UI.fade_visible.bind(_summit_card.get_parent(), false))


## Free ride: the coming or current sprint's line, or "" to hide the sprint card.
func show_sprint(text: String) -> void:
	UI.fade_visible(_sprint_card.get_parent(), text != "")
	_sprint_text.text = text


## Free ride: the sprint result card for about 10 seconds.
func show_sprint_result(text: String) -> void:
	_sprint_result_text.text = text
	UI.fade_visible(_sprint_result_card.get_parent(), true)
	get_tree().create_timer(10.0).timeout.connect(UI.fade_visible.bind(_sprint_result_card.get_parent(), false))


## A number that changes meaning grows and settles; with Reduce motion it flashes the accent colour instead.
func pop(label: Control, grow := 1.35) -> void:
	var t := label.create_tween()
	if Profile.data.reduce_motion:
		label.self_modulate = UI.C.accent
		t.tween_property(label, "self_modulate", Color.WHITE, 0.5)
		return
	label.pivot_offset = label.size / 2.0
	t.tween_property(label, "scale", Vector2.ONE * grow, 0.12)
	t.tween_property(label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shows a short note (like the camera view's name) in the message label for a few seconds.
func flash(text: String, seconds := 2.0) -> void:
	_say(text)
	get_tree().create_timer(seconds).timeout.connect(_clear_message.bind(text))


## Shows text in the message line, or fades the line out for "" (the old text stays while it fades).
func _say(text: String) -> void:
	if text != "":
		_message.text = text
	UI.fade_visible(_message, text != "")


func _clear_message(text: String) -> void:
	if _message.text == text:
		_say("")


func _on_start() -> void:
	Recorder.start(Profile.data.ftp_w)
	Recorder.note("trainer", Trainer.trainer.id if Trainer.trainer is BleDevice else "simulated")
	if _route:
		Recorder.note("route", _route.name)
		Recorder.note("route_id", RouteLibrary.selected_id)
	if _workout:
		_start_workout()


## Starts the workout player, or puts it back where the note says when continuing an interrupted ride.
func _start_workout(note := {}) -> void:
	var samples: int = Recorder.ride.samples.t.size()
	_workout_start = int(note.get("start", samples))
	_player = WorkoutPlayer.new()
	add_child(_player)
	_player.setup(_workout.name, note.get("segments", _workout.segments), Profile.data.ftp_w, Trainer, Recorder)
	_player.ends_on_failure = _workout.get("template") == "ramp-test"
	_player.test_ended.connect(func(): _say(tr("Ramp test over. Cool down, then press Finish.")))
	if note:  # the player ticks once per stored sample, so the samples since the note are workout seconds
		_player.resume_at(int(note.elapsed) + samples - int(note.at), note.offset)
		_workout_graph.segments = _player.segments
	Audio.watch_workout(_player, Recorder)
	_player.completed.connect(finish_ride.bind(tr("Workout complete.")))
	_player.block_changed.connect(_block_changed)
	_note_workout()


## The workout and where it is, for the report and for continuing after a crash.
func _note_workout() -> void:
	Recorder.note("workout", {"name": _workout.name, "template": _workout.get("template", ""), "segments": _player.segments, "start": _workout_start,
		"offset": _player.offset, "elapsed": _player.elapsed, "at": Recorder.ride.samples.t.size()})


func _set_offset(step: float) -> void:
	if _player:
		_player.set_offset(_player.offset + step)
		_note_workout()


func _exit_tree() -> void:
	WorkoutLibrary.selected = {}  # the next ride from the menu is a free ride


func _effort(rpm: int) -> void:
	var sim := Trainer.trainer as SimulatedTrainer
	if sim:
		sim.add_effort(rpm)


## A controller button: harder or easier by the same rule as the keys (RideKeys.target).
func _on_control(action: String) -> void:
	_reveal()
	RideKeys.apply(1 if action in ["shift_up", "plus"] else -1, Trainer, _on_trainer_side)


## The trainer-side setting the HUD's labelled pair changes now, or "".
func _trainer_kind() -> String:
	return RideKeys.target(Trainer, not _workout.is_empty(), false)


## The labelled − + pair: a gear or the workout intensity.
func _trainer_side(direction: int) -> void:
	match _trainer_kind():
		"gear":
			Trainer.shift(direction)
		"intensity":
			_set_offset(0.05 * direction)


func _on_trainer_side(action: String) -> void:
	_trainer_side(1 if action == "plus" else -1)


## Ride keys (RideKeys) in _input, so a focused button never swallows them; holding harder/easier repeats.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		_reveal()
	elif (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if _reveal():
			_swallow_until = Time.get_ticks_msec() + 200
		if Time.get_ticks_msec() < _swallow_until:
			get_viewport().set_input_as_handled()  # this tap only brings the controls back
			return
	if (_keys_card.visible or _more_card.get_parent().visible) and event is InputEventKey and event.pressed \
			and event.keycode == KEY_ESCAPE:
		_keys_card.hide()
		_more_card.get_parent().hide()
		get_viewport().set_input_as_handled()
		return
	if _settings:
		return  # its sliders and switches take the keys, Esc closes it
	var action := RideKeys.action_for(event)
	if action == "":
		return
	get_viewport().set_input_as_handled()
	_reveal()
	if action == "help":
		_toggle_keys()
	elif action == "debug":
		_debug_label.get_parent().visible = not _debug_label.get_parent().visible
	elif action == "camera":
		camera_pressed.emit()
	elif action == "pause":
		if Recorder.state != RideRecorder.State.IDLE:  # before the first pedal stroke there is nothing to pause
			_toggle_pause()
	elif action == "lap":
		if Recorder.state == RideRecorder.State.RECORDING:
			Recorder.lap()
	else:
		RideKeys.apply(1 if action == "harder" else -1, Trainer, _on_trainer_side)


## The key list and the low frame rate offer, centred over the HUD and hidden until needed.
## The debug view (F3, every build): a small card at the left edge with the virtual shifting state, the
## last command sent to the trainer and the trainer in use, hidden at the start of each ride.
func _build_debug() -> void:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.theme_type_variation = "HudPanel"
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT, PRESET_MODE_MINSIZE, 16)
	add_child(panel)
	_debug_label = Label.new()
	_debug_label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_debug_label.theme_type_variation = "MutedLabel"
	panel.add_child(_debug_label)


func _build_overlays() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	_keys_card = UI.card(stack)
	UI.section(_keys_card, "Keys")
	for entry in RideKeys.KEYS:
		if entry.get("hidden", false):
			continue
		var line := UI.row(_keys_card, 4)
		for key in RideKeys.key_names(entry):
			UI.keycap(line, key)
		UI.label(line, entry.text).size_flags_vertical = SIZE_SHRINK_CENTER
	UI.button(_keys_card, "Close", _toggle_keys).size_flags_horizontal = SIZE_SHRINK_END
	_keys_card = _keys_card.get_parent()
	_keys_card.hide()
	_offer_card = UI.card(stack)
	_offer_card.get_parent().hide()
	_more_card = UI.card(stack)  # small windows: the rarer controls, moved here by _relayout
	UI.button(_more_card, "Close", _toggle_more).size_flags_horizontal = SIZE_SHRINK_END
	_more_card.get_parent().hide()


## Sound and graphics (the profile screen's, saved the same way) in a modal over the ride. A running ride pauses
## while it is open, and resumes when it closes only if opening it paused it. Returns the modal.
func open_settings() -> UI.Modal:
	if _settings:
		return _settings
	_settings_paused = Recorder.state == RideRecorder.State.RECORDING or Recorder.auto_paused
	Recorder.pause()  # also turns an auto-pause into a held one, so pedalling doesn't resume behind the modal
	_settings = UI.modal(self, "Settings")
	var area := ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 220.0, 100.0, 420.0)  # the title and Close stay on screen
	_settings.body.add_child(area)
	_settings.body.move_child(area, 0)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	area.add_child(list)
	preload("res://scenes/profile_screen.gd").settings(list)
	_settings.add_button("Close", "primary", Callable())
	_settings.tree_exited.connect(func():
		_settings = null
		if _settings_paused:
			Recorder.resume())
	return _settings


func _toggle_keys() -> void:
	_keys_card.visible = not _keys_card.visible


## "Running at 38 fps. Drop to Medium graphics?" with Drop and Keep, once per ride.
func _offer_low_fps() -> void:
	Graphics.offered = true
	var lower: String = Graphics.lower_level()
	var level: String = tr(GraphicsService.NAMES[lower])
	UI.label(_offer_card, tr("Running at %d fps. Drop to %s graphics?") % [roundi(Graphics.avg30()), level])
	var buttons := UI.row(_offer_card, 8)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	UI.button(buttons, "Keep", _offer_card.get_parent().hide)
	UI.primary_button(buttons, tr("Drop to %s") % level, func():
		Graphics.set_preset(lower)
		_offer_card.get_parent().hide())
	_offer_card.get_parent().show()


func _update_buttons() -> void:
	var idle := Recorder.state == RideRecorder.State.IDLE
	_reconnect.visible = Trainer.trainer == null
	_status_row.visible = Trainer.trainer == null
	var remembered: String = Trainer.remembered.get("trainer", {}).get("name", "")
	if Trainer.trainer is SimulatedTrainer:
		_trainer_name.text = tr(Trainer.trainer.display_name)
	elif Trainer.trainer:
		_trainer_name.text = "%s · %s" % [tr(Trainer.trainer.display_name), tr(Trainer.trainer.kind_label())]
	else:
		_trainer_name.text = "%s · %s" % [remembered, tr("Not connected")] if remembered else tr("Not connected")
	_pause.visible = not idle
	var paused := Recorder.state == RideRecorder.State.PAUSED
	UI.caps(_pause, "Resume" if paused else "Pause")
	UI.set_icon(_pause, "play" if paused else "pause")
	_lap.visible = Recorder.state == RideRecorder.State.RECORDING
	_finish.visible = not idle
	_finish_gap.visible = _finish.visible
	_back.visible = idle
	_times.visible = idle
	_times_row.visible = idle and not _layout_compact  # small windows keep the time of day in the "More" card


## Holding Finish for a second ends the ride; letting go earlier only says how.
func _finish_down() -> void:
	_finish_fill.size = Vector2(0, _finish.size.y)
	_finish_tween = create_tween()
	_finish_tween.tween_property(_finish_fill, "size:x", _finish.size.x, FINISH_HOLD_S)
	_finish_tween.tween_callback(finish_ride)


func _finish_up() -> void:
	if _finish_tween and _finish_tween.is_running():
		_finish_tween.kill()
		_finish_fill.size.x = 0
		flash(tr("Hold to finish"))


func _toggle_pause() -> void:
	if Recorder.state == RideRecorder.State.PAUSED:
		Recorder.resume()
	else:
		Recorder.pause()


## Ends the ride and opens its report; note is shown on it (for example "Route complete.").
## A demo always ends on the demo report, with its note.
func finish_ride(note := "") -> void:
	if Demo.active:
		note = tr("Demo finished · %d fps on average at %s graphics") % [Graphics.ride_fps(), tr(GraphicsService.NAMES[Graphics.settings.preset])]
	RideReport.open(get_tree(), Recorder.finish(), "demo" if Demo.active else "after_ride", note)
