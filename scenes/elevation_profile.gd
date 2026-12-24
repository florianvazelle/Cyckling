class_name ElevationProfile
extends Control
## The route's elevation as a filled line, with the rider's position.
## from/to show only part of the route (to < 0: its end); by_grade colours each column by steepness.

const POINTS := 300
const GRADE_COLUMNS := 30

var route: Route:
	set(value):
		route = value
		queue_redraw()
var distance := 0.0:
	set(value):
		distance = value
		queue_redraw()
var from := 0.0
var to := -1.0
var by_grade := false


func _init() -> void:
	accessibility_name = TranslationServer.translate("Elevation profile")
	custom_minimum_size = Vector2(300, 80)


func _draw() -> void:
	if route == null:
		return
	var end := route.distance if to < 0.0 else to
	var length := maxf(end - from, 1.0)
	var low := INF
	var high := -INF
	for i in POINTS + 1:
		var e := route.ele_at(from + length * i / POINTS)
		low = minf(low, e)
		high = maxf(high, e)
	var span := maxf(high - low, 50.0)
	var line := PackedVector2Array([Vector2(0, size.y)])
	for i in POINTS + 1:
		var d := from + length * i / POINTS
		line.append(Vector2(size.x * i / POINTS, size.y * (1.0 - (route.ele_at(d) - low) / span * 0.9)))
	line.append(Vector2(size.x, size.y))
	if by_grade:  # GRADE_COLUMNS bands, each coloured by its average grade, so sample noise doesn't flicker
		var per := POINTS / GRADE_COLUMNS
		for k in GRADE_COLUMNS:
			var band := line.slice(1 + k * per, 2 + (k + 1) * per)
			var grade := (route.ele_at(from + length * (k + 1) / GRADE_COLUMNS) - route.ele_at(from + length * k / GRADE_COLUMNS)) \
				/ (length / GRADE_COLUMNS) * 100.0
			band.insert(0, Vector2(band[0].x, size.y))
			band.append(Vector2(band[-1].x, size.y))
			draw_colored_polygon(band, grade_colour(grade))
	else:
		draw_colored_polygon(line, Color(UI.C.brand_dark, 0.8))
	var x := size.x * clampf((distance - from) / length, 0.0, 1.0)
	draw_line(Vector2(x, 0), Vector2(x, size.y), UI.C.text, 2.0)


## Green under 3 %, yellow under 6 %, orange under 9 %, red above (the workout zone colours).
static func grade_colour(grade: float) -> Color:
	var zones := WorkoutGraph.ZONES
	return zones[2][1] if grade < 3.0 else zones[3][1] if grade < 6.0 else zones[4][1] if grade < 9.0 else zones[5][1]
