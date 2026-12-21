extends RefCounted


func _button(parent: Control, text: String, rect: Rect2) -> void:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	parent.add_child(b)


func test_reports_broken_layout(t) -> void:
	var root := Control.new()
	t.root.add_child(root)
	_button(root, "A", Rect2(10, 10, 120, 44))
	_button(root, "B", Rect2(60, 20, 120, 44))  # overlaps A
	_button(root, "Tiny", Rect2(300, 10, 20, 20))
	_button(root, "Away", Rect2(2000, 10, 120, 44))
	var found := LayoutCheck.problems(root, Rect2(0, 0, 1152, 648))
	var text := "\n".join(found)
	t.check(text.contains("'A' overlaps") and text.contains("'B'"), "overlap found: %s" % text)
	t.check(text.contains("'Tiny' is ") and text.contains("under 44 px"), "small control found")
	t.check(text.contains("'Away' is outside"), "off-window control found")
	t.check(found.size() == 3, "nothing else reported, got %d" % found.size())
	root.free()


func test_clean_layout(t) -> void:
	var root := Control.new()
	t.root.add_child(root)
	_button(root, "A", Rect2(10, 10, 120, 44))
	_button(root, "B", Rect2(140, 10, 120, 44))
	t.check(LayoutCheck.problems(root, Rect2(0, 0, 1152, 648)).is_empty(), "no problems")
	root.free()


func test_compact_thresholds(t) -> void:
	t.check(not UI.is_compact(Vector2(1152, 648)), "base size is the full layout")
	t.check(UI.is_compact(Vector2(853, 640)), "narrow is compact")
	t.check(UI.is_compact(Vector2(1152, 533)), "short is compact")


func test_banner_text(t) -> void:
	var segments := [{"duration": 600, "from": 50.0, "to": 75.0}, {"duration": 720, "from": 90.0, "to": 90.0},
		{"duration": 240, "from": 55.0, "to": 55.0}, {"duration": 720, "from": 90.0, "to": 90.0},
		{"duration": 15, "from": 200.0, "to": 200.0}]
	var banner := HudFormat.workout_banner("Sweet Spot", segments, 1, 250, 0.0, 598, 225)
	t.check(banner.now == "Sweet Spot · tempo 1 of 2 · 9:58 left · target 225 W", "now: " + banner.now)
	t.check(banner.next == "Next: 4:00 recovery at 138 W", "next: " + banner.next)
	var last := HudFormat.workout_banner("SS", segments, 4, 250, 0.0, 15, 500)
	t.check(last.now.ends_with("0:15 left · on feel") and last.next == "Last block", "on feel, last block: %s" % [last])
	t.check(HudFormat.workout_banner("SS", segments, 3, 250, -0.1, 60, 200).next.contains("at 450 W"), "offset applied to next target")


func test_free_ride_block_text(t) -> void:
	var free := {"duration": 600, "from": 50.0, "to": 50.0, "free": true}
	var easy := {"duration": 600, "from": 50.0, "to": 50.0}
	var segments := [easy, free, {"duration": 600, "from": 90.0, "to": 90.0}]
	var now := HudFormat.workout_banner("FR", segments, 1, 200, 0.0, 598, 100)
	t.check(now.now == "FR · free ride · 9:58 left", "now in a free block, no target: " + now.now)
	t.check(HudFormat.workout_banner("FR", segments, 0, 200, 0.0, 60, 100).next == "Next: 10:00 free ride", "next is free")
	t.check(HudFormat.block_text({"duration": 1200, "from": 50.0, "to": 50.0, "free": true}, 200) == "20:00 free ride",
		"block list line")
	t.check(HudFormat.block_text(easy, 200) == "10:00 at 100 W", "an easy 50 % block keeps its watts")


func test_lap_times(t) -> void:
	var laps := HudFormat.lap_times([0, 300, 550], 700)
	t.check(laps == {"lap": 3, "time": 150, "best": 250}, "lap 3, 2:30 in, best 4:10, got %s" % [laps])
	t.check(HudFormat.lap_times([0], 42).best == -1, "no completed lap yet")


func test_trainer_command(t) -> void:
	var got := HudFormat.trainer_command({"sim": 4.1}, "SIMULATION", 8.2)
	t.check(got == "SIMULATION · road 8.2 %\nsent grade 4.10 %", "got " + got)
	t.check(HudFormat.trainer_command({"erg": 185}, "ERG", 0.0).ends_with("sent ERG 185 W"), "erg watts")
	t.check(HudFormat.trainer_command({}, "SIMULATION", 0.0).ends_with("nothing sent yet"), "before any command")


func test_power_subline(t) -> void:
	t.check(HudFormat.power_subline(250, 200, 75.0) == "125 % FTP · 3.3 W/kg", "got " + HudFormat.power_subline(250, 200, 75.0))
	t.check(HudFormat.power_subline(null, 200, 75.0) == "", "nothing without power")


func test_adjust_parts(t) -> void:
	for c in [["gear", 12, ["Gear", "12", "/ 24"]], ["intensity", 0.05, ["Intensity", "+5", "%"]],
			["intensity", -0.1, ["Intensity", "-10", "%"]], ["erg", 180, ["", "", ""]],
			["", 0, ["", "", ""]]]:
		t.check(HudFormat.adjust_parts(c[0], c[1]) == c[2], "%s: got %s" % [c[0], HudFormat.adjust_parts(c[0], c[1])])


## Every symbol in screen text must exist in the bundled font, or the web build shows empty boxes.
func test_ui_text_glyphs(t) -> void:
	var font := ThemeDB.fallback_font
	for dir in ["res://scenes", "res://scripts"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			var source := FileAccess.get_file_as_string(dir.path_join(file))
			for line in source.split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for i in line.length():
					var code := line.unicode_at(i)
					if code > 127 and not font.has_char(code):
						t.check(false, "%s uses %s (U+%04X), missing from the font" % [file, line[i], code])
	var french := FileAccess.get_file_as_string("res://assets/i18n/strings.csv")
	for i in french.length():
		var code := french.unicode_at(i)
		if code > 127 and not font.has_char(code):
			t.check(false, "strings.csv uses %s (U+%04X), missing from the font" % [french[i], code])


func test_ride_prompt(t) -> void:
	var S := RideRecorder.State
	t.check(HudFormat.ride_prompt(S.IDLE, false, false) == "Start pedalling to begin", "before the first stroke")
	t.check(HudFormat.ride_prompt(S.PAUSED, true, false) == "Paused · Start pedalling to resume", "auto-paused")
	t.check(HudFormat.ride_prompt(S.PAUSED, false, false) == "", "manual pause keeps the context")
	t.check(HudFormat.ride_prompt(S.RECORDING, false, false) == "", "riding keeps the context")
	t.check(HudFormat.ride_prompt(S.PAUSED, true, true) == "Your power meter went quiet", "quiet wins")
	t.check(HudFormat.ride_prompt(S.IDLE, false, true) == "Your power meter went quiet", "quiet before the start")


func test_hr_range_and_climb_line(t) -> void:
	t.check(HudFormat.hr_range(190) == Vector2i(95, 190), "50-100 %% of max HR, got %s" % HudFormat.hr_range(190))
	t.check(HudFormat.hr_range(null) == Vector2i(60, 200), "default scale")
	var line := HudFormat.climb_line("1.50 km", 90.4, 540)
	t.check(line == "1.50 km to the top · 90 m to climb · 9:00", "got " + line)


func test_sprint_text(t) -> void:
	var lines := [
		[HudFormat.sprint_line(300, 320.4, 620.4, 0, 0.0), "300 m sprint in 320 m"],
		[HudFormat.sprint_line(300, 0.0, 150.0, 11, -6.2), "300 m sprint · 150 m to go · 0:11 · rival 6 m ahead"],
		[HudFormat.sprint_line(200, 0.0, 40.0, 9, 3.0), "200 m sprint · 40 m to go · 0:09 · you lead by 3 m"],
		[HudFormat.sprint_line(200, 0.0, 190.0, 1, -0.3), "200 m sprint · 190 m to go · 0:01 · level with the rival"],
		[HudFormat.sprint_result(21, 610, 820, 0.8, -1, true), "0:21 · 610 W average · 820 W peak\nYou won by 0.8 s · new best!"],
		[HudFormat.sprint_result(17, 400, 520, -3.2, 14, false), "0:17 · 400 W average · 520 W peak\nRival won by 3.2 s · best 0:14"],
		[HudFormat.sprint_result(24, 375, 375, -0.01, 24, false), "0:24 · 375 W average · 375 W peak\nDead heat with the rival · best 0:24"],
	]
	for pair in lines:
		t.check(pair[0] == pair[1], "got " + pair[0])


func test_fonts(t) -> void:
	var theme := UI.theme()
	for variation in ["FocalLabel", "MetricLabel"]:
		var f := theme.get_font("font", variation)
		var size := theme.get_font_size("font_size", variation)
		var narrow := f.get_string_size("111", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var wide := f.get_string_size("888", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		t.check(is_equal_approx(narrow, wide), "%s digits are tabular: 111 is %.1f px, 888 is %.1f px" % [variation, narrow, wide])
	var display: FontVariation = theme.get_font("font", "TitleLabel")
	t.check(display.base_font.has_char("É".unicode_at(0)), "the display face draws É itself")
	t.check(theme.default_font is FontVariation, "body text uses the bundled text face")
