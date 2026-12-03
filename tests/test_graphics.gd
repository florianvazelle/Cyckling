extends RefCounted

const DIR := "user://test/graphics"


func _graphics(t) -> GraphicsService:
	t.clean(DIR)
	var g := GraphicsService.new()
	g.settings_path = DIR + "/graphics.json"
	g.load_settings()
	return g


func test_pick(t) -> void:
	t.check(GraphicsService.pick(["web"], "NVIDIA GeForce RTX 3060") == "low", "web is low")
	t.check(GraphicsService.pick(["mobile"], "Adreno 640") == "low", "mobile is low")
	t.check(GraphicsService.pick([], "Intel(R) UHD Graphics 620") == "medium", "Intel UHD is medium")
	t.check(GraphicsService.pick([], "llvmpipe (LLVM 15.0.7, 256 bits)") == "medium", "llvmpipe is medium")
	t.check(GraphicsService.pick([], "NVIDIA GeForce RTX 3060") == "high", "dedicated is high")


func test_settings_kept(t) -> void:
	var g := _graphics(t)
	t.check(g.settings.preset in GraphicsService.LEVELS, "first launch picks a preset")
	g.set_preset("low")
	g.set_value("fps_counter", true)
	g.set_value("install_hint_shown", 2)
	g.load_settings()
	t.check(g.settings.preset == "low" and g.settings.fps_counter and g.settings.install_hint_shown == 2, "kept: %s" % g.settings)
	g.free()


func test_corrupt_file(t) -> void:
	t.clean(DIR)
	var file := FileAccess.open(DIR + "/graphics.json", FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var g := GraphicsService.new()
	g.settings_path = DIR + "/graphics.json"
	g.load_settings()
	var expected := GraphicsService.pick(GraphicsService.platform_features(), RenderingServer.get_video_adapter_name())
	t.check(g.settings.preset == expected and not g.settings.fps_counter, "falls back to a pick: %s" % g.settings)
	g.free()


func test_next_scale(t) -> void:
	t.check(GraphicsService.next_scale(1.0, [40, 40], 1.0) == 1.0, "2 slow seconds are not enough")
	t.check(is_equal_approx(GraphicsService.next_scale(1.0, [40, 40, 40], 1.0), 0.9), "3 s under 45 steps down")
	t.check(is_equal_approx(GraphicsService.next_scale(0.55, [30, 30, 30], 1.0), 0.5), "never below half the preset")
	var fast := []
	fast.resize(10)
	fast.fill(60)
	t.check(is_equal_approx(GraphicsService.next_scale(0.5, fast, 0.8), 0.6), "10 s over 55 steps up")
	t.check(is_equal_approx(GraphicsService.next_scale(0.75, fast, 0.8), 0.8), "never above the preset")
	t.check(GraphicsService.next_scale(0.5, fast.slice(1), 0.8) == 0.5, "9 fast seconds are not enough")


func test_should_offer(t) -> void:
	t.check(not GraphicsService.should_offer(30.0, "low", false), "never on Low")
	t.check(not GraphicsService.should_offer(38.0, "high", true), "only once")
	t.check(GraphicsService.should_offer(38.0, "high", false), "38 fps on High")
	t.check(not GraphicsService.should_offer(50.0, "medium", false), "not at 50 fps")


func test_paused_ride_idles(t) -> void:
	var g := _graphics(t)
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	g.watch(rec)
	rec.start(200)
	rec.pause()
	t.check(Engine.max_fps == 0, "outside a ride the frame rate is not capped")
	rec.resume()
	g.in_ride = true
	rec.pause()
	t.check(Engine.max_fps == GraphicsService.PAUSED_FPS, "paused ride capped at 10")
	rec.resume()
	t.check(Engine.max_fps == 0, "resumed ride uncapped")
	rec.finish()
	t.check(Engine.max_fps == GraphicsService.PAUSED_FPS, "waiting for the first pedal stroke is capped too")
	g.in_ride = false
	t.check(Engine.max_fps == 0, "leaving the ride uncaps")
	rec.free()
	g.free()


func test_scenery_per_preset(t) -> void:
	var low := 0
	var high := 0
	for area in Areas.DEFS:
		for name in Areas.DEFS[area].props:
			low += GraphicsService.prop_count(name, "low", area)
			high += GraphicsService.prop_count(name, "high", area)
			t.check(GraphicsService.prop_count(name, "high", area) == Areas.DEFS[area].props[name][0], "High keeps %s" % name)
	t.check(low < high, "Low has less scenery (%d < %d)" % [low, high])
	t.check(GraphicsService.PRESETS.low.grass == 0.0, "no grass on Low")
	t.check(GraphicsService.PRESETS.medium.grass < GraphicsService.PRESETS.high.grass, "High grows grass further out")



func test_world_per_preset(t) -> void:
	var p := GraphicsService.PRESETS
	t.check(p.low.shadows == "" and p.low.grass == 0.0, "Low has no sun shadows and no grass")
	t.check(p.low.clouds == 1 and p.low.detail == "low", "Low draws one cloud layer and the light terrain")
	for level in ["medium", "high"]:
		t.check(p[level].shadows != "" and p[level].shadow_atlas > 0, "%s has sun shadows" % level)
		t.check(p[level].clouds == 2 and p[level].detail == "full", "%s draws two cloud layers and full terrain" % level)
	t.check(p.high.shadow_distance > p.medium.shadow_distance, "High casts shadows further than Medium")


func test_install_hint(t) -> void:
	t.check(not GraphicsService.show_install_hint(false, false, 0), "not off the web")
	t.check(not GraphicsService.show_install_hint(true, true, 0), "not when installed")
	t.check(not GraphicsService.show_install_hint(true, false, 3), "not after 3 launches")
	t.check(GraphicsService.show_install_hint(true, false, 2), "third launch still shows it")


func test_bench_report(t) -> void:
	t.check(Bench.report("low", 150, 300000, 10 << 20, 60.0).over.is_empty(), "at the Low budget is within it")
	t.check(Bench.report("low", 151, 1, 0, 60.0).over.size() == 1, "one draw call over Low is reported")
	t.check(Bench.report("high", 300, 1000001, 65 << 20, 60.0).over.size() == 2, "triangles and texture memory over")


func test_sky_palette(t) -> void:
	for name in ["morning", "golden", "night"]:
		var look := SkyPalette.look(name)
		for field in SkyPalette.FIELDS:
			t.check(look.has(field), "%s has %s" % [name, field])
		t.check(SkyPalette.fog_color(name) == look.horizon, "%s fog is its horizon colour" % name)
	t.check(SkyPalette.look("dusk") == SkyPalette.LOOKS.morning, "unknown time of day falls back to the morning")
