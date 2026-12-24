class_name StarButton
extends Button
## A favourite toggle drawn as a star, filled in the accent colour when on.


func _init() -> void:
	toggle_mode = true
	flat = true
	focus_mode = FOCUS_NONE
	custom_minimum_size = Vector2(UI.MIN_TOUCH, UI.MIN_TOUCH)
	accessibility_name = TranslationServer.translate("Favourite")
	toggled.connect(func(_on): queue_redraw())


func _draw() -> void:
	var c := size / 2.0
	var points := PackedVector2Array()
	for i in 10:
		var r := 11.0 if i % 2 == 0 else 4.6
		var a := -PI / 2.0 + i * PI / 5.0
		points.append(c + Vector2(cos(a), sin(a)) * r)
	if button_pressed:
		draw_colored_polygon(points, UI.C.accent)
	else:
		points.append(points[0])
		draw_polyline(points, UI.C.muted, 1.5)
