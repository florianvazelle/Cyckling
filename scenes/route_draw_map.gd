class_name RouteDrawMap
extends Control
## The route editor's offline map: relief shading, roads and towns of the road pack, and the route being drawn.
## Zoom with the wheel, pinch, +/− or the shoulder buttons; pan by dragging, or with the arrows or the stick once
## Enter has taken the map. A tap, a click or Enter (at the crosshair) asks for a point. Reads the pack through draft.

signal tapped(lat: float, lon: float)
signal view_settled  # after a zoom or pan, once the view stops moving: the editor loads tiles then

const MIN_WIDTH_M := 5000.0  # the closest view is about this wide
const SETTLE := 0.2  # seconds without movement before the view counts as settled
const DRAG_START := 8.0  # pixels: less is a tap
const PAN_STEP := 0.25  # of the view per arrow press
const ROAD_COLOURS := {0: Color("f6c619", 0.85), 1: Color("f4f6fb", 0.85)}
const CHUNK := 8192  # points per draw call: the renderer drops a call that is much bigger
## Roads drawn by scale: [metres per pixel at most, highest class drawn]. Legs still use every road of their level;
## the rest would bury the map, and slow it down on phones.
const DRAWN := [[10.0, 9], [25.0, 6], [60.0, 4], [120.0, 2], [400.0, 1], [INF, 0]]
const DETAIL_PX := 2.0  # road shapes are drawn on a grid of about this many pixels

var draft: RouteDraft
var fine := false  # zoomed in: every road of the tiles in view is drawn
var centre := Vector2(46.5, 2.5)  # (lat, lon)
var scale_px := 60.0  # pixels per degree of latitude
var _lines := []  # per class, chunks of segment pairs in pixels of the view they were fetched for
var _lines_xf := Transform2D()  # that view's map-to-pixels transform
var _towns := []
var _shades := {}  # tile name -> ImageTexture, or null when the pack has none
var _settle := 0.0
var _press := {}  # {at: Vector2, moved: bool} while a mouse button or a finger is down
var _touches := {}  # finger index -> position, for pinch
var _crosshair := false  # the keyboard or a controller has taken the map: arrows pan, Enter adds a point


func _init() -> void:
	accessibility_name = TranslationServer.translate("Map")
	focus_mode = FOCUS_ALL
	clip_contents = true
	custom_minimum_size = Vector2(200, 140)


## Shows the whole pack.
func open(d: RouteDraft) -> void:
	draft = d
	_towns = RidePacks.towns(d.pack)
	_towns.sort_custom(func(a, b): return a.population > b.population)
	var b: Array = d.pack.bounds if d.pack.bounds.size() == 4 else [41.3, -5.2, 51.1, 9.6]
	fit([b[0], b[1], b[2], b[3]])


## Fits [south, west, north, east] in view, with a margin so its ends and markers stay clear of the edges.
func fit(area: Array) -> void:
	centre = Vector2((area[0] + area[2]) / 2.0, (area[1] + area[3]) / 2.0)
	var w := maxf(size.x, custom_minimum_size.x)
	var h := maxf(size.y, custom_minimum_size.y)
	scale_px = minf(h / maxf(area[2] - area[0], 0.01), w / maxf((area[3] - area[1]) * _cos(), 0.01)) * 0.8
	_moved()


## [south, west, north, east] in view.
func area() -> Array:
	var half_h := size.y / 2.0 / scale_px
	var half_w := size.x / 2.0 / (scale_px * _cos())
	return [centre.x - half_h, centre.y - half_w, centre.x + half_h, centre.y + half_w]


func _cos() -> float:
	return cos(deg_to_rad(centre.x))


## Map (lon, lat) degrees to pixels.
func _xform() -> Transform2D:
	var sx := scale_px * _cos()
	return Transform2D(Vector2(sx, 0), Vector2(0, -scale_px), size / 2.0 - Vector2(centre.y * sx, -centre.x * scale_px))


func to_screen(lat: float, lon: float) -> Vector2:
	return _xform() * Vector2(lon, lat)


func to_lat_lon(at: Vector2) -> Vector2:
	var p := _xform().affine_inverse() * at
	return Vector2(p.y, p.x)


func zoom_by(factor: float, around: Vector2) -> void:
	var before := to_lat_lon(around)
	var widest := scale_px
	if draft and draft.pack.bounds.size() == 4:
		var b: Array = draft.pack.bounds
		widest = minf(size.y / maxf(b[2] - b[0], 0.01), size.x / maxf((b[3] - b[1]) * _cos(), 0.01)) * 0.8
	var closest := size.x / (MIN_WIDTH_M / (Route.EARTH_RADIUS * PI / 180.0) * _cos())
	scale_px = clampf(scale_px * factor, minf(widest, closest), closest)
	var after := to_lat_lon(around)
	centre += before - after
	_moved()


func pan_by(pixels: Vector2) -> void:
	centre += Vector2(pixels.y / scale_px, -pixels.x / (scale_px * _cos()))
	_moved()


func _moved() -> void:
	_settle = SETTLE
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_settle -= delta
	if _settle <= 0.0:
		set_process(false)
		view_settled.emit()


## Called by the editor after it set fine for this view: fetches the road lines once.
func refresh_roads() -> void:
	if draft == null or draft.router == null:
		return
	var a := area()
	var margin: float = (a[2] - a[0]) * 0.15  # a little beyond the edges, so a short pan shows roads at once
	var metres_per_px := Route.EARTH_RADIUS * PI / 180.0 / scale_px
	var max_class := 0
	for tier in DRAWN:
		if metres_per_px <= tier[0]:
			max_class = tier[1]
			break
	var raw: Array = draft.router.lines(a[0] - margin, a[1] - margin, a[2] + margin, a[3] + margin, DETAIL_PX / scale_px, fine, max_class)
	_lines_xf = _xform()
	_lines = []
	for seg: PackedVector2Array in raw:
		var px := _lines_xf * seg  # once here, not every frame
		var chunks := []
		for k in range(0, px.size(), CHUNK):
			chunks.append(px.slice(k, k + CHUNK))
		_lines.append(chunks)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_by(1.25, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_by(0.8, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_press_or_release(mb.pressed, mb.position)
		accept_event()
	elif event is InputEventMouseMotion and _press and _touches.size() < 2:
		_drag_to((event as InputEventMouseMotion).position, (event as InputEventMouseMotion).relative)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		if _touches.size() >= 2:
			_press = {}  # a pinch is never a tap
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _touches.size() >= 2 and _touches.has(sd.index):
			var other: Vector2 = _touches[_touches.keys().filter(func(k): return k != sd.index)[0]]
			var before := (_touches[sd.index] as Vector2).distance_to(other)
			_touches[sd.index] = sd.position
			var after := sd.position.distance_to(other)
			if before > 1.0:
				zoom_by(after / before, (sd.position + other) / 2.0)
			pan_by(sd.relative / 2.0)
		accept_event()
	elif event is InputEventMagnifyGesture:
		zoom_by((event as InputEventMagnifyGesture).factor, (event as InputEventMagnifyGesture).position)
		accept_event()
	elif event is InputEventPanGesture:
		pan_by((event as InputEventPanGesture).delta * 8.0)
		accept_event()
	elif event.is_pressed():
		_key(event)


func _press_or_release(pressed: bool, at: Vector2) -> void:
	if pressed:
		_press = {"at": at, "moved": false}
		grab_focus()
	elif _press:
		if not _press.moved:
			_crosshair = false
			var p := to_lat_lon(at)
			tapped.emit(p.x, p.y)
		_press = {}


func _drag_to(at: Vector2, relative: Vector2) -> void:
	if not _press.moved and at.distance_to(_press.at) < DRAG_START:
		return
	_press.moved = true
	pan_by(relative)  # pan_by moves the map itself: it follows the pointer


## Keyboard and controller: Enter (A) takes the map, then arrows or the stick pan, +/− or the shoulder buttons zoom,
## Enter adds the point under the crosshair, and Esc (B) gives the arrows back to moving between controls.
func _key(event: InputEvent) -> void:
	var zoom_in := event.is_action("ui_page_up") or _is_key(event, [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD]) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER)
	var zoom_out := event.is_action("ui_page_down") or _is_key(event, [KEY_MINUS, KEY_KP_SUBTRACT]) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER)
	var step := size * PAN_STEP
	if zoom_in or zoom_out:
		zoom_by(1.5 if zoom_in else 1.0 / 1.5, size / 2.0)
	elif not _crosshair:
		if not event.is_action("ui_accept"):
			return  # arrows move the focus as on any control
		_crosshair = true
		queue_redraw()
	elif event.is_action("ui_cancel"):
		_crosshair = false
		queue_redraw()
	elif event.is_action("ui_left"):  # pan_by drags the map: to look west, drag it east
		pan_by(Vector2(step.x, 0))
	elif event.is_action("ui_right"):
		pan_by(Vector2(-step.x, 0))
	elif event.is_action("ui_up"):
		pan_by(Vector2(0, step.y))
	elif event.is_action("ui_down"):
		pan_by(Vector2(0, -step.y))
	elif event.is_action("ui_accept"):
		var p := to_lat_lon(size / 2.0)
		tapped.emit(p.x, p.y)
	else:
		return
	accept_event()


static func _is_key(event: InputEvent, keys: Array) -> bool:
	return event is InputEventKey and (event as InputEventKey).keycode in keys


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_EXIT and _crosshair:
		_crosshair = false
		queue_redraw()
	elif what == NOTIFICATION_FOCUS_ENTER:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.C.bg)
	if draft == null:
		return
	var xf := _xform()
	var a := area()
	for la in range(floori(a[0]), floori(a[2]) + 1):
		for lo in range(floori(a[1]), floori(a[3]) + 1):
			var tex := _shade(RidePacks.tile_name(la, lo))
			if tex:
				var tl := xf * Vector2(lo, la + 1)
				draw_texture_rect(tex, Rect2(tl, xf * Vector2(lo + 1, la) - tl), false, Color(0.36, 0.43, 0.58))  # relief under the roads, never competing with them
	draw_set_transform_matrix(xf * _lines_xf.affine_inverse())  # the fetched view moved or zoomed to this one
	for c in range(_lines.size() - 1, -1, -1):  # big roads last, on top
		var colour: Color = ROAD_COLOURS.get(c, Color(UI.C.text, 0.35 if c >= 8 else 0.6))
		for chunk: PackedVector2Array in _lines[c]:
			draw_multiline(chunk, colour, 2.0 if c <= 1 and fine else 1.0, c <= 1)
	draw_set_transform_matrix(Transform2D())
	_draw_towns(xf)
	_draw_route(xf)
	if _crosshair:
		var m := size / 2.0
		draw_line(m - Vector2(10, 0), m + Vector2(10, 0), UI.C.accent, 2.0)
		draw_line(m - Vector2(0, 10), m + Vector2(0, 10), UI.C.accent, 2.0)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), UI.C.accent, false, 2.0)


func _shade(tile: String) -> ImageTexture:
	if not _shades.has(tile):
		var img := RidePacks.shade(draft.pack, tile)
		_shades[tile] = ImageTexture.create_from_image(img) if img else null
	return _shades[tile]


## Biggest first, skipping any label that would overlap one already drawn.
func _draw_towns(xf: Transform2D) -> void:
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size() - 2
	var taken: Array[Rect2] = []
	var view := Rect2(Vector2.ZERO, size)
	for t in _towns:
		if t.place > (1 if fine else 0):
			continue
		var at := xf * Vector2(t.lon, t.lat)
		if not view.has_point(at):
			continue
		var text: String = t.name
		var box := Rect2(at + Vector2(6, -font_size), font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size) + Vector2(4, 4))
		if taken.any(func(r): return r.intersects(box)):
			continue
		taken.append(box)
		draw_circle(at, 3.5 if t.place == 0 else 2.5, UI.C.text)
		draw_string_outline(font, at + Vector2(7, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, UI.C.bg)
		draw_string(font, at + Vector2(7, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UI.C.text)


func _draw_route(xf: Transform2D) -> void:
	for leg in draft.legs:
		var p: PackedFloat64Array = leg.points
		var line := PackedVector2Array()
		for k in range(0, p.size(), 2):
			line.append(Vector2(p[k + 1], p[k]))
		draw_polyline(xf * line, UI.C.shadow, 7.5, true)
		draw_polyline(xf * line, UI.C.brand, 4.5, true)  # no road is green: yellow read as one more main road
	for i in draft.points.size():
		var at := xf * Vector2(draft.points[i].y, draft.points[i].x)
		var last := i == draft.points.size() - 1
		draw_circle(at, 7.0 if last else 5.0, UI.C.on_accent)
		draw_circle(at, 5.0 if last else 3.5, UI.C.text if i == 0 else UI.C.brand)  # the start stands out in white
