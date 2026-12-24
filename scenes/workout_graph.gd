class_name WorkoutGraph
extends Control
## Draws workout blocks as bars (height = % FTP, colour = zone), the FTP line, a time axis,
## the rider's power so far and the current position.

const ZONES := [[56, Color("8a8f98")], [76, Color("3d8fd6")], [91, Color("3fb36b")], [106, Color("e8c547")],
	[121, Color("ef8a3a")], [150, Color("e0503f")], [INF, Color("9b6bd6")]]
## A free ride block has no target: UI.C.muted at 55 % over the panel, apart from every zone (recovery grey included).
const FREE_COLOUR := Color("5d6b85")

var ftp := 200
## Small rows (mini charts) skip labels.
var labels := true
var segments := []:
	set(value):
		segments = value
		queue_redraw()
var position_s := -1:
	set(value):
		position_s = value
		queue_redraw()
## Rider power per second since the workout started.
var power: Array = []
## Heart rate per second since the workout started, drawn on the hr_range bpm scale.
var hr: Array = []
var hr_range := Vector2i(60, 200)


func _init() -> void:
	accessibility_name = TranslationServer.translate("Workout profile")
	custom_minimum_size = Vector2(300, 110)


func _draw() -> void:
	var total := 0
	var top := 150.0
	for s in segments:
		total += s.duration
		top = maxf(top, maxf(s.from, s.to) + 10.0)
	if total == 0:
		return
	var axis := 14.0 if labels else 0.0
	var h := size.y - axis
	var x := 0.0
	for s in segments:
		var w: float = s.duration / float(total) * size.x
		if s.get("free", false):
			draw_colored_polygon(_wave(x, w, h, top), FREE_COLOUR)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x, h), Vector2(x, h * (1.0 - s.from / top)),
				Vector2(x + w, h * (1.0 - s.to / top)), Vector2(x + w, h)]), block_colour(s))
		x += w
	if not power.is_empty():
		var line := PackedVector2Array()
		for i in mini(power.size(), total):
			if power[i] != null:
				line.append(Vector2(i / float(total) * size.x, h * (1.0 - clampf(power[i] * 100.0 / ftp, 0.0, top) / top)))
		if line.size() > 1:
			draw_polyline(line, Color.WHITE, 1.5)
	if not hr.is_empty():
		var shown := hr.slice(0, total)
		draw_hr(self, shown, hr_range, Rect2(0, 0, shown.size() / float(total) * size.x, h))
	var ftp_y := h * (1.0 - 100.0 / top)
	draw_dashed_line(Vector2(0, ftp_y), Vector2(size.x, ftp_y), Color(UI.C.muted, 0.6), 1.0, 6.0)
	if labels:
		var font := UI.font(UI.TEXT_BOLD_FONT)
		draw_string(font, Vector2(4, ftp_y - 4), "FTP %d W" % ftp, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.C.muted)
		for k in 5:
			var t := total * k / 4
			var tx := clampf(t / float(total) * size.x, 0.0, size.x - 34.0)
			draw_string(font, Vector2(tx, size.y - 2), "%d:%02d" % [t / 60, t % 60] if total < 3600 else "%dh%02d" % [t / 3600, t / 60 % 60],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.C.muted)
	if position_s >= 0:
		var px := position_s / float(total) * size.x
		draw_line(Vector2(px, 0), Vector2(px, h), Color.WHITE, 2.0)


## Heart rate as a line across area on the bpm scale, with "HR a–b bpm" at the top right; nothing without heart rate.
static func draw_hr(canvas: Control, values: Array, bpm: Vector2i, area: Rect2) -> void:
	var line := PackedVector2Array()
	var span := maxf(bpm.y - bpm.x, 1.0)
	for i in values.size():
		if values[i] != null:
			line.append(Vector2(area.position.x + area.size.x * i / maxf(values.size(), 1.0),
				area.end.y - area.size.y * clampf((values[i] - bpm.x) / span, 0.0, 1.0)))
	if line.size() < 2:
		return
	canvas.draw_polyline(line, UI.C.error, 1.5)
	var text := TranslationServer.translate("HR %d–%d bpm") % [bpm.x, bpm.y]
	var font := UI.font(UI.TEXT_BOLD_FONT)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	canvas.draw_string(font, Vector2(canvas.size.x - width - 4, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.C.error)


## A free ride block: no target, so its top ripples around 50 % FTP, with the same wavelength on every chart size.
static func _wave(x: float, w: float, h: float, top: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(x, h)])
	var steps := maxi(ceili(w / 2.0), 1)
	for i in steps + 1:
		var px := x + w * i / steps
		points.append(Vector2(px, h * (1.0 - (50.0 + 10.0 * sin(TAU * px / 40.0)) / top)))
	points.append(Vector2(x + w, h))
	return points


## A block's bar colour: its zone, or FREE_COLOUR for a free ride block.
static func block_colour(block: Dictionary) -> Color:
	return FREE_COLOUR if block.get("free", false) else zone_colour((block.from + block.to) / 2.0)


static func zone_colour(pct: float) -> Color:
	for zone in ZONES:
		if pct < zone[0]:
			return zone[1]
	return ZONES.back()[1]
