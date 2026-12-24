class_name ZoneGauge
extends Control
## A thin bar of the power zones (from WorkoutGraph.ZONES, up to TOP % FTP) with a marker at the current power.

## The gauge ends here; harder efforts pin the marker to the end.
const TOP := 150.0

## Current power as % of FTP, or null for no marker.
var pct: Variant = null:
	set(value):
		pct = value
		queue_redraw()


func _init() -> void:
	accessibility_name = TranslationServer.translate("Power zones")
	custom_minimum_size.y = 6
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var from := 0.0
	for zone in WorkoutGraph.ZONES:
		var to := minf(zone[0], TOP)
		draw_rect(Rect2(from / TOP * size.x, 0, (to - from) / TOP * size.x - 1.0, size.y), Color(zone[1], 0.85))
		from = to
		if from >= TOP:
			break
	if pct != null:
		var x := marker_x(pct, size.x)
		draw_rect(Rect2(x - 2.0, -3.0, 4.0, size.y + 6.0), UI.C.text)


## Where the marker for pct sits on a gauge width px wide.
static func marker_x(at: float, width: float) -> float:
	return clampf(at, 0.0, TOP) / TOP * width
