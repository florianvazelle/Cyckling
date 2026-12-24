class_name RouteMap
extends Control
## A small top-down map of the whole route with the rider's dot.

const POINTS := 300

var route: Route:
	set(value):
		route = value
		queue_redraw()
var distance := 0.0:
	set(value):
		distance = value
		queue_redraw()


func _init() -> void:
	accessibility_name = TranslationServer.translate("Route map")
	custom_minimum_size = Vector2(120, 90)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if route == null:
		return
	var points := PackedVector2Array()
	for i in POINTS + 1:
		var p := route.position_at(route.distance * i / POINTS)
		points.append(Vector2(p.x, p.z))  # x east, z south: screen y grows south too
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	var scale_by := minf((size.x - 8.0) / maxf(box.size.x, 1.0), (size.y - 8.0) / maxf(box.size.y, 1.0))
	var offset := size / 2.0 - box.get_center() * scale_by
	for i in points.size():
		points[i] = points[i] * scale_by + offset
	draw_polyline(points, Color(UI.C.text, 0.8), 2.0, true)
	var at := route.position_at(distance)
	draw_circle(Vector2(at.x, at.z) * scale_by + offset, 4.0, UI.C.accent)
