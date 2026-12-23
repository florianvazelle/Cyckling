extends RefCounted


func _b(duration: int, pct: float) -> Dictionary:
	return {"kind": "steady", "duration": duration, "from": pct, "to": pct}


func test_group_round_trip(t) -> void:
	var group := {"times": 3, "blocks": [_b(60, 100.0), _b(60, 60.0), _b(30, 120.0), _b(30, 60.0),
		{"kind": "ramp", "duration": 120, "from": 60.0, "to": 90.0}]}
	var items := [_b(600, 55.0), group, {"kind": "free", "duration": 300, "from": 50.0, "to": 50.0}]
	var flat := WorkoutEdit.flatten(items)
	t.check(flat.segments.size() == 1 + 15 + 1, "5 blocks × 3 between two: %d" % flat.segments.size())
	t.check(flat.layout == [{"start": 1, "count": 5, "times": 3}], "layout %s" % [flat.layout])
	t.check(flat.segments[16].get("free", false), "the free block stays free")
	t.check(WorkoutEdit.items_from(flat.segments, flat.layout) == items, "groups come back as saved")


func test_import_folds(t) -> void:
	var on := {"duration": 300, "from": 105.0, "to": 105.0}
	var off := {"duration": 180, "from": 55.0, "to": 55.0}
	var items := WorkoutEdit.items_from([{"duration": 600, "from": 50.0, "to": 75.0}, on, off, on, off, on, off, on, off])
	t.check(items.size() == 2 and items[0].kind == "ramp", "warm-up ramp then a group: %s" % [items])
	t.check(items[1].times == 4 and items[1].blocks.size() == 2 and items[1].blocks[0].from == 105.0, "2 blocks × 4")


func test_limits(t) -> void:
	var b := WorkoutEdit.clamp_block({"kind": "steady", "duration": 3, "from": 450.0, "to": 10.0})
	t.check(b.duration == 10 and b.from == 300.0 and b.to == 300.0, "clamped to 10 s and 300 %%: %s" % [b])
	t.check(WorkoutEdit.clamp_block(_b(62, 90.0)).duration == 60, "5 s steps")


func test_validate(t) -> void:
	t.check(WorkoutEdit.validate([], "X") != "", "no blocks refused")
	t.check(WorkoutEdit.validate([_b(60, 90.0)], "  ") != "", "empty name refused")
	t.check(WorkoutEdit.validate([{"times": 3, "blocks": [_b(14400, 60.0)]}], "Long") != "", "over 10 h refused")
	t.check(WorkoutEdit.validate([_b(60, 90.0)], "Ok") == "", "a valid workout")
