extends RefCounted


func test_marker_in_its_zone(t) -> void:
	var width := 300.0
	var x := ZoneGauge.marker_x(100.0, width)
	t.check(x > 91.0 / ZoneGauge.TOP * width and x < 106.0 / ZoneGauge.TOP * width, "100 %% FTP sits in the threshold segment (x %.1f)" % x)
	t.check(WorkoutGraph.zone_colour(100.0) == WorkoutGraph.ZONES[3][1], "and that segment is the threshold colour")
	t.check(ZoneGauge.marker_x(400.0, width) == width and ZoneGauge.marker_x(-5.0, width) == 0.0, "the marker stays on the gauge")


func test_tile_ink_contrast(t) -> void:
	var lum := func(c: Color) -> float: return c.srgb_to_linear().get_luminance() + 0.05
	for fill in WorkoutGraph.ZONES.map(func(z): return z[1]) + [UI.C.raised]:
		var ink := UI.ink_on(fill)
		var ratio: float = maxf(lum.call(fill), lum.call(ink)) / minf(lum.call(fill), lum.call(ink))
		t.check(ratio >= 4.5, "text on %s has %.1f:1 contrast" % [fill.to_html(false), ratio])
	t.check(UI.ink_on(WorkoutGraph.zone_colour(100.0)) == UI.C.on_accent, "threshold yellow takes dark text")
	t.check(UI.ink_on(UI.C.raised) == UI.C.text, "the neutral tile takes light text")
