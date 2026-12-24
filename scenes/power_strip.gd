class_name PowerStrip
extends Control
## Power as bars coloured by zone, with an FTP reference line and an optional target line.
## window_s > 0 shows only the most recent seconds (the HUD's last 10 minutes); 0 shows everything.

var ftp := 200
var window_s := 600
var power: Array = []:
	set(value):
		power = value
		queue_redraw()
var target: Array = []  # per-second target watts, same length as power or longer
var hr: Array = []  # per-second heart rate, drawn as a line on the hr_range scale
var hr_range := Vector2i(60, 200)


func _init() -> void:
	accessibility_name = TranslationServer.translate("Power")
	custom_minimum_size = Vector2(300, 70)


func _draw() -> void:
	var first := maxi(power.size() - window_s, 0) if window_s > 0 else 0
	var count := window_s if window_s > 0 else maxi(power.size(), 1)
	var top := ftp * 1.6
	for i in range(first, power.size()):
		if power[i] != null:
			top = maxf(top, power[i] * 1.05)
	var step := size.x / count
	for i in range(first, power.size()):
		if power[i] == null:
			continue
		var h: float = power[i] / top * size.y
		var x := (i - first) * step
		draw_rect(Rect2(x, size.y - h, maxf(step, 1.0), h), WorkoutGraph.zone_colour(power[i] * 100.0 / ftp))
	if target.size() > first:
		var line := PackedVector2Array()
		for i in range(first, mini(target.size(), first + count)):
			if target[i] != null:  # no target before the workout started
				line.append(Vector2((i - first) * step, size.y - target[i] / top * size.y))
		if line.size() > 1:
			draw_polyline(line, Color.WHITE, 1.5)
	if hr.size() > first:
		var values := hr.slice(first, first + count)
		WorkoutGraph.draw_hr(self, values, hr_range, Rect2(0, 0, step * values.size(), size.y))
	var ftp_y := size.y - ftp / top * size.y
	draw_dashed_line(Vector2(0, ftp_y), Vector2(size.x, ftp_y), Color(UI.C.muted, 0.6), 1.0, 6.0)
	draw_string(UI.font(UI.TEXT_BOLD_FONT), Vector2(4, ftp_y - 4), "FTP %d W" % ftp, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		UI.C.muted)
