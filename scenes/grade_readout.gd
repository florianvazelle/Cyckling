class_name GradeReadout
extends VBoxContainer
## The ride's grade in the lap card: ▲ uphill, ▼ downhill or no arrow on the flat, then the grade without its
## sign, both in the steepness colour; under them the altitude and the metres climbed. One widget draws all
## three modes, so they can't drift apart (the canvas's UiGrade component).

var _arrow: TextureRect
var _value: Label
var _ele: Label
var _climbed: Label


func _init() -> void:
	add_theme_constant_override("separation", -2)
	var top := UI.row(self, 4)
	_arrow = UI.icon(top, "triangle", UI.C.text, 20)
	_value = UI.label(top, "", "MetricLabel")
	var line := UI.row(self, 4)
	_ele = UI.label(line, "", "SmallLabel")
	UI.icon(line, "mountain", UI.C.text, 14)
	_climbed = UI.label(line, "", "SmallLabel")


## Small windows: the number at the HUD's line size, like the metric cells, so a route's lap card still fits.
func set_compact(compact: bool) -> void:
	_value.theme_type_variation = "HudLineLabel" if compact else "MetricLabel"
	_arrow.custom_minimum_size = Vector2.ONE * (14 if compact else 20)


func show_grade(grade: float, ele: float, climbed: float) -> void:
	var mode := HudFormat.grade_mode(grade)
	var colour := HudFormat.grade_text_colour(grade)
	_arrow.visible = mode != "flat"
	_arrow.flip_v = mode == "down"
	_arrow.modulate = colour
	_value.text = "%.1f %%" % absf(snappedf(grade, 0.1))
	_value.add_theme_color_override("font_color", colour)
	_ele.text = "%d m ·" % roundi(ele)
	_climbed.text = "%d m" % roundi(climbed)
