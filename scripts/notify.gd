extends CanvasLayer
## App-wide notifications (notifications spec): one short message at a time, above every screen, coloured by
## kind. ok and info go by themselves; warn and error stay until clicked, Esc or a newer one. The Notify autoload.

const LIFETIME := 3.0
const KINDS := {"ok": ["check", "OkLabel"], "info": ["info", ""], "warn": ["alert", "WarnLabel"],
	"error": ["error", "ErrorLabel"]}
const MARGIN := 12.0
const MAX_WIDTH := 560.0

var text := ""  # the notification shown, "" when none
var kind := ""
var _root: Control
var _box: PanelContainer
var _icon: TextureRect
var _label: Label
var _timer: Timer
var _anchor: Control  # the screen's notify_anchor the box is placed by, null for the window's bottom


func _ready() -> void:
	layer = 129  # above the scene-change cover (128): a message raised just before UI.go stays in view
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE  # clicks outside the box reach the screen
	_root.theme = UI.theme()  # a CanvasLayer is out of the window theme's reach
	add_child(_root)
	_box = PanelContainer.new()
	_box.theme_type_variation = "HudPanel"
	_box.visible = false
	_box.gui_input.connect(_on_box_input)
	_root.add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	_icon = UI.icon(row, "info", UI.C.text, 20)
	_label = UI.label(row, "")
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(clear)
	add_child(_timer)
	get_tree().root.size_changed.connect(_on_resize)
	var trainer := get_node_or_null("/root/Trainer")  # by path: -s runners compile this without autoload names
	if trainer:
		trainer.message.connect(say)


## Shows text as a notification of kind (ok, info, warn, error). seconds overrides the lifetime; 0 keeps the
## default: LIFETIME for ok and info, until dismissed for warn and error. "" text shows nothing.
func say(message: String, message_kind := "info", seconds := 0.0) -> void:
	if message == "":
		return
	print("[%s] %s" % [message_kind, message])  # in godot.log too, so a ride's Bluetooth drops can be read afterwards
	var same: bool = _box.visible and _box.get_meta("fade_to", true) and message == text and message_kind == kind
	text = message
	kind = message_kind if KINDS.has(message_kind) else "info"
	var life := seconds if seconds > 0.0 else (LIFETIME if kind in ["ok", "info"] else 0.0)
	if life > 0.0:
		_timer.start(life)
	else:
		_timer.stop()
	if same:
		return  # the same message again: only its lifetime restarts
	_icon.texture = load("res://assets/ui/icons/%s.svg" % KINDS[kind][0])
	_icon.modulate = UI.C.get(kind, UI.C.text) if kind != "info" else UI.C.text
	_label.theme_type_variation = KINDS[kind][1]
	_label.text = message
	_label.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE if kind in ["warn", "error"] else AccessibilityServer.LIVE_POLITE
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.fade_visible(_box, true)  # first: _process stops while the box is hidden
	_place()


## Shows an {ok, message} result: ok as an ok notification, else as an error.
func result(r: Dictionary) -> void:
	say(r.get("message", ""), "ok" if r.get("ok", false) else "error")


## Hides the notification shown, if any.
func clear() -> void:
	_timer.stop()
	text = ""
	kind = ""
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE  # fading out, it no longer takes clicks
	_release()
	UI.fade_visible(_box, false)


func _on_resize() -> void:
	if text:
		_place()


func _on_box_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		clear()
		_box.accept_event()


## Esc dismisses a warn or error first, before the screen's Back; never while a modal is open.
func _input(event: InputEvent) -> void:
	if kind in ["warn", "error"] and event.is_action_pressed("ui_cancel") and not _modal_open():
		clear()
		get_viewport().set_input_as_handled()


func _modal_open() -> bool:
	return get_tree().root.find_children("*", "Control", true, false).any(func(n): return n is UI.Modal)


## Picks the screen's notify_anchor and sizes the box to its text within that anchor's width. Sides, set by the
## anchor's notify_side meta: "above" (UI.footer, the default) just above it; "line" (the ride HUD's message line)
## centred in it, which grows to the box's height as the old message label did; "bottom" (the route editor's map) at
## the bottom inside it. A "line" or "bottom" anchor wins over a footer. No anchor: the bottom of the window.
func _place() -> void:
	_release()
	_anchor = null
	for node in get_tree().get_nodes_in_group("notify_anchor"):
		if node is Control and node.is_visible_in_tree() and not node.is_queued_for_deletion():
			if _anchor == null or _side(_anchor) == "above":
				_anchor = node
	var window := _root.get_viewport_rect().size
	var cap := minf(window.x - 2 * MARGIN, MAX_WIDTH)
	if _anchor:
		cap = minf(cap, _anchor.size.x)
	var font := _label.get_theme_font("font")
	var natural := font.get_string_size(_label.atr(_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x
	var chrome := _box.get_combined_minimum_size().x - _label.get_combined_minimum_size().x
	_label.custom_minimum_size.x = maxf(0.0, minf(natural + 2.0, cap - chrome))
	set_process(true)
	_process(0.0)


## Follows the box's wrapped height (an autowrapped label knows it only once it has its width) and the anchor,
## which moves when a "line" anchor grows.
func _process(_delta: float) -> void:
	if not _box.visible:
		set_process(false)
		return
	var fit := _box.get_combined_minimum_size()
	if _box.size != fit:
		_box.size = fit
	if is_instance_valid(_anchor) and _side(_anchor) == "line" and text != "":
		_anchor.custom_minimum_size.y = fit.y
	_position()


func _position() -> void:
	var window := _root.get_viewport_rect().size
	var area := Rect2(MARGIN, window.y - MARGIN, window.x - 2 * MARGIN, 0)
	var side := "above"
	if is_instance_valid(_anchor) and _anchor.is_inside_tree():
		area = _anchor.get_global_rect()
		side = _side(_anchor)
	var y: float = {"above": area.position.y - 8 - _box.size.y, "bottom": area.end.y - 8 - _box.size.y}.get(side,
		area.get_center().y - _box.size.y / 2)
	var at := Vector2(area.get_center().x - _box.size.x / 2, y)
	_box.position = at.clamp(Vector2(MARGIN, MARGIN), (window - _box.size - Vector2(MARGIN, MARGIN)).max(Vector2.ZERO))


func _side(anchor: Control) -> String:
	return anchor.get_meta("notify_side", "above")


## Gives a "line" anchor its own height back.
func _release() -> void:
	if is_instance_valid(_anchor) and _side(_anchor) == "line":
		_anchor.custom_minimum_size.y = 0
