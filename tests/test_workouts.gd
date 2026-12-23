extends RefCounted

const DIR := "user://test/workouts"


func _player(t, segments: Array, ftp := 200) -> Array:
	t.clean(DIR)
	var service := TrainerService.new()
	service.settings_path = DIR + "/settings.json"
	service.devices_path = DIR + "/devices.json"
	service.use_simulated()
	service.trainer.effort = 100
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(ftp)
	rec.set_values({"power": 150, "cadence": 85})  # pedalling, so the ride does not auto-pause
	var player := WorkoutPlayer.new()
	player.setup("Test", segments, ftp, service, rec)
	return [player, service, rec]


func _free(objects: Array) -> void:
	for o in objects:
		o.free()


func _run(rec: RideRecorder, seconds: int) -> void:
	for i in seconds:
		rec.tick()


func test_fractionne_12_reps(t) -> void:
	var segments := WorkoutLibrary.expand(WorkoutLibrary.template("fractionne-30-30"), {"reps": 12, "work_pct": 125})
	var work := segments.filter(func(s): return s.duration == 30 and s.from == 125.0)
	t.check(work.size() == 12, "12 work blocks at 125 %%, got %d" % work.size())
	var i := segments.find(work[0])
	t.check(segments[i + 1].from == 50.0, "each work block followed by rest")


func test_param_clamped(t) -> void:
	var p := WorkoutLibrary.clamp_params(WorkoutLibrary.template("fractionne-30-30"), {"reps": 99})
	t.check(p.reps == 30.0, "limited to maximum")


func test_steady_hour_metrics(t) -> void:
	var m := WorkoutLibrary.metrics([{"duration": 3600, "from": 100.0, "to": 100.0}])
	t.check(m.duration == 3600 and is_equal_approx(m.if, 1.0) and is_equal_approx(m.tss, 100.0), "IF 1.00, TSS 100: %s" % m)


func test_all_templates_expand(t) -> void:
	var templates := WorkoutLibrary.templates()
	t.check(templates.size() >= 12, "at least 12 templates")
	for template in templates:
		var segments := WorkoutLibrary.expand(template, {})
		t.check(not segments.is_empty() and WorkoutLibrary.metrics(segments).duration > 0, template.id + " expands")
	t.check(not WorkoutLibrary.template("ramp-test").is_empty(), "ramp test present")


func test_filters_and_sort(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	var all := WorkoutLibrary.entries()
	var short_hard := WorkoutLibrary.filter(all, {"max_minutes": 45, "effort": "hard"})
	t.check(short_hard.all(func(e): return e.duration <= 2700 and e.if >= 0.85 and e.if < 0.95), "≤ 45 min and hard only")
	var by_tss := WorkoutLibrary.sort(all, "most TSS")
	var ordered := true
	for i in by_tss.size() - 1:
		ordered = ordered and by_tss[i].tss >= by_tss[i + 1].tss
	t.check(ordered, "decreasing TSS")
	t.check(WorkoutLibrary.filter(all, {"search": "30/30"}).size() == 1, "search by name")


func test_variant_and_favorite_persist(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	var id := WorkoutLibrary.save_variant("fractionne-30-30", "My 30/30", {"reps": 12})
	WorkoutLibrary.set_favorite(id, true)
	var mine := WorkoutLibrary.entries().filter(func(e): return e.name == "My 30/30")
	t.check(mine.size() == 1 and mine[0].params.reps == 12.0 and mine[0].favorite, "variant with 12 reps, favourite")
	t.check(WorkoutLibrary.sort(WorkoutLibrary.entries(), "default")[0].id == id, "favourites first")


func test_block_change(t) -> void:
	var o := _player(t, [{"duration": 300, "from": 50.0, "to": 50.0}, {"duration": 180, "from": 110.0, "to": 110.0}])
	var player: WorkoutPlayer = o[0]
	var service: TrainerService = o[1]
	t.check(service.mode == TrainerService.Mode.ERG and service.erg_watts == 100, "100 W in first block")
	_run(o[2], 300)
	t.check(service.erg_watts == 220 and player.index == 1, "220 W at 5 min, got %d" % service.erg_watts)
	_free(o)


func test_pause_holds_block(t) -> void:
	var o := _player(t, [{"duration": 300, "from": 50.0, "to": 50.0}, {"duration": 180, "from": 110.0, "to": 110.0}])
	_run(o[2], 100)
	var left: int = o[0].block_time_left()
	o[2].pause()
	_run(o[2], 120)
	o[2].resume()
	t.check(o[0].block_time_left() == left, "remaining time unchanged by pause")
	_free(o)


func test_sprint_on_feel(t) -> void:
	var o := _player(t, [{"duration": 60, "from": 60.0, "to": 60.0}, {"duration": 15, "from": 200.0, "to": 200.0}, {"duration": 60, "from": 50.0, "to": 50.0}])
	var service: TrainerService = o[1]
	_run(o[2], 60)
	t.check(service.mode == TrainerService.Mode.SIMULATION and service.gears_active(), "the sprint is ridden on gears")
	_run(o[2], 15)
	t.check(service.mode == TrainerService.Mode.ERG and service.erg_watts == 100, "ERG back after the sprint")
	_free(o)


func test_workout_erg_switch(t) -> void:
	var o := _player(t, [{"duration": 60, "from": 100.0, "to": 100.0}, {"duration": 60, "from": 50.0, "to": 50.0, "free": true},
		{"duration": 60, "from": 100.0, "to": 100.0}])
	var player: WorkoutPlayer = o[0]
	var service: TrainerService = o[1]
	t.check(player.erg and service.mode == TrainerService.Mode.ERG, "every workout starts in ERG")
	player.set_erg(false)
	t.check(service.mode == TrainerService.Mode.SIMULATION and service.gears_active(), "ERG off: grade and gears")
	t.check(player.current_target() == 200, "the target stays as a guide")
	player.set_offset(-0.1)
	player.set_erg(true)
	t.check(service.mode == TrainerService.Mode.ERG and service.erg_watts == 180, "ERG back on with the -10 % offset")
	player.set_offset(0.0)
	_run(o[2], 60)
	t.check(WorkoutPlayer.is_on_feel(player.current()) and service.mode == TrainerService.Mode.SIMULATION, "free ride block on gears")
	_run(o[2], 60)
	t.check(service.mode == TrainerService.Mode.ERG and service.erg_watts == 200, "the next target block restores ERG")
	_free(o)


func test_offset(t) -> void:
	var o := _player(t, [{"duration": 300, "from": 100.0, "to": 100.0}])
	o[0].set_offset(-0.1)
	t.check(o[1].erg_watts == 180, "200 W at -10 % is 180 W")
	_free(o)


func test_skip_starts_lap(t) -> void:
	var o := _player(t, [{"duration": 300, "from": 50.0, "to": 50.0}, {"duration": 180, "from": 110.0, "to": 110.0}])
	_run(o[2], 180)
	o[0].skip()
	_run(o[2], 10)
	t.check(o[0].index == 1 and o[2].ride.laps == [0, 180], "next block and new lap, laps %s" % [o[2].ride.laps])
	_free(o)


func test_seven_blocks_seven_laps(t) -> void:
	var segments := []
	for i in 7:
		segments.append({"duration": 30 + i, "from": 60.0, "to": 60.0})
	var o := _player(t, segments)
	var completed := [false]
	o[0].completed.connect(func(): completed[0] = true)
	_run(o[2], 300)
	var ride: Dictionary = o[2].finish()
	t.check(completed[0], "completed")
	t.check(ride.lap_summaries.size() == 7, "7 laps, got %d" % ride.lap_summaries.size())
	_free(o)


func test_ramp_block_moves_target(t) -> void:
	var o := _player(t, [{"duration": 100, "from": 50.0, "to": 100.0}])
	_run(o[2], 50)
	t.check(o[1].erg_watts == 150, "halfway through the 50-100 %% ramp at 200 W FTP is 150 W, got %d" % o[1].erg_watts)
	_free(o)


func _ramp(t) -> Array:
	var o := _player(t, [{"duration": 60, "from": 50.0, "to": 50.0}, {"duration": 120, "from": 150.0, "to": 150.0},
		{"duration": 300, "from": 40.0, "to": 40.0}])
	o[0].ends_on_failure = true
	o[2].set_values({"power": 300, "cadence": 85})  # holding the 300 W step
	return o


func test_ramp_ends_on_failure(t) -> void:
	var o := _ramp(t)
	var ended := [false]
	o[0].test_ended.connect(func(): ended[0] = true)
	_run(o[2], 70)
	o[2].set_values({"power": 200, "cadence": 85})  # under 80 % of the 300 W step, still pedalling
	_run(o[2], 10)
	t.check(ended[0] and o[0].index == 2 and o[0].elapsed == 180, "cool-down after 10 s under, at %d" % o[0].elapsed)
	t.check(o[2].ride.laps == [0, 60, 80], "new lap at the failure, laps %s" % [o[2].ride.laps])
	t.check(o[1].erg_watts == 80, "cool-down target, got %d" % o[1].erg_watts)
	_free(o)


func test_ramp_short_dip_goes_on(t) -> void:
	var o := _ramp(t)
	_run(o[2], 70)
	o[2].set_values({"power": 200, "cadence": 85})
	_run(o[2], 6)
	o[2].set_values({"power": 300, "cadence": 85})
	_run(o[2], 10)
	o[2].set_values({"power": 200, "cadence": 85})
	_run(o[2], 6)
	t.check(o[0].index == 1, "still on the step")
	_free(o)


func test_ramp_warmup_and_stop_not_judged(t) -> void:
	var o := _ramp(t)
	o[2].set_values({"power": 0, "cadence": 85})
	_run(o[2], 30)
	t.check(o[0].index == 0, "0 W in the warm-up does not end the test")
	o[2].set_values({"power": 300, "cadence": 85})
	_run(o[2], 40)
	o[2].set_values({"power": 0, "cadence": 0})  # stops dead on the step: auto-paused, not failed
	_run(o[2], 30)
	o[2].set_values({"power": 200, "cadence": 85})
	_run(o[2], 9)
	t.check(o[0].index == 1, "a stop resets the count, still on the step")
	_free(o)


func test_library_in_french(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	WorkoutLibrary.save_variant("zone-2", "Tuesday club", {})
	var all := WorkoutLibrary.entries()
	var english := WorkoutLibrary.filter(all, {"goal": "Endurance"})
	TranslationServer.set_locale("fr")
	t.check(WorkoutLibrary.filter(all, {"goal": "Endurance"}) == english, "same goal filter result in French")
	var found := WorkoutLibrary.filter(all, {"search": "longue mont"})
	t.check(found.size() == 1 and found[0].id == "long-climb", "French name search, got %d" % found.size())
	t.check(WorkoutLibrary.filter(all, {"search": "seuil"}).size() >= 1, "French goal search")
	var club := all.filter(func(e): return e.name == "Tuesday club")
	t.check(club.size() == 1 and TranslationServer.translate(club[0].name) == "Tuesday club", "variant name kept as typed")
	TranslationServer.set_locale("en")


func test_import_persists_and_deletes(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	JsonFile.write(WorkoutLibrary.store_path, {"favorites": [], "variants": []})  # store from before imports
	t.check(WorkoutLibrary.entries().size() == WorkoutLibrary.templates().size(), "old store still loads")
	var blocks := [{"duration": 600, "from": 50.0, "to": 75.0}, {"duration": 300, "from": 90.0, "to": 90.0},
		{"duration": 600, "from": 50.0, "to": 50.0, "free": true}]
	var id := WorkoutLibrary.save_import("Coach Tuesday", blocks)
	WorkoutLibrary.set_favorite(id, true)
	var mine := WorkoutLibrary.entries().filter(func(e): return e.id == id)
	t.check(mine.size() == 1 and mine[0].source == "import" and WorkoutLibrary.segments(mine[0]) == blocks, "same blocks after reload: %s" % [mine])
	t.check(mine[0].duration == 1500 and mine[0].favorite, "metrics and favourite")
	var plain := WorkoutLibrary.metrics(blocks.map(func(b): return {"duration": b.duration, "from": b.from, "to": b.to}))
	t.check(mine[0].tss == plain.tss, "a free block counts at 50 % in TSS")
	WorkoutLibrary.delete_import(id)
	t.check(WorkoutLibrary.entries().all(func(e): return e.id != id), "deleted")
	t.check(id not in JsonFile.read(WorkoutLibrary.store_path).favorites, "removed from favourites")


func test_tabs_and_race_filter(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	WorkoutLibrary.set_favorite("zone-2", true)
	var variant := WorkoutLibrary.save_variant("zone-2", "Tuesday club", {})
	WorkoutLibrary.set_favorite(variant, true)
	WorkoutLibrary.save_import("Coach", [{"duration": 600, "from": 60.0, "to": 60.0}])
	var all := WorkoutLibrary.entries()
	t.check(WorkoutLibrary.in_tab(all, "Favourites").size() == 2, "2 favourites")
	t.check(WorkoutLibrary.in_tab(all, "My workouts").size() == 2, "import and variant under My workouts")
	t.check(WorkoutLibrary.in_tab(all, "Library").size() == WorkoutLibrary.templates().size(), "templates under Library")
	for race in WorkoutLibrary.RACES:
		var tagged := WorkoutLibrary.filter(all, {"race": race})
		t.check(not tagged.is_empty() and tagged.all(func(e): return race in e.race), race + " keeps only tagged workouts")
		t.check(tagged.any(func(e): return e.goal == "Triathlon"), race + " lists a triathlon session")
		t.check(tagged.all(func(e): return e.source != "import"), race + " leaves imports out")


func test_beginner_templates_are_gentler(t) -> void:
	var beginners := WorkoutLibrary.templates().filter(func(x): return x.has("beginner_of"))
	t.check(beginners.size() >= 4, "4 beginner templates")
	t.check(WorkoutLibrary.filter(WorkoutLibrary.entries(), {"search": "First"}).size() == beginners.size(), "search First finds them all")
	for b in beginners:
		var mine := WorkoutLibrary.expand(b, {})
		var parent := WorkoutLibrary.expand(WorkoutLibrary.template(b.beginner_of), {})
		var peak := func(segs): return segs.reduce(func(m, s): return maxf(m, maxf(s.from, s.to)), 0.0)
		t.check(WorkoutLibrary.metrics(mine).if < WorkoutLibrary.metrics(parent).if, b.id + " lower IF")
		t.check(peak.call(mine) < peak.call(parent), b.id + " lower peak")
		t.check(mine[0].duration >= parent[0].duration and mine[0].from <= parent[0].from, b.id + " gentler warm-up")


func test_resume_at_same_place(t) -> void:
	var segments := [{"duration": 300, "from": 50.0, "to": 50.0}, {"duration": 300, "from": 70.0, "to": 70.0},
		{"duration": 600, "from": 60.0, "to": 100.0}, {"duration": 300, "from": 50.0, "to": 50.0}]
	var a := _player(t, segments)
	a[0].set_offset(0.05)
	_run(a[2], 720)  # 2 min into block 3
	var before := [a[0].index, a[0].block_time_left(), a[0].current_target()]
	var b := _player(t, JSON.parse_string(JSON.stringify(segments)))  # segments come back from current.jsonl
	b[0].resume_at(720, 0.05)
	t.check([b[0].index, b[0].block_time_left(), b[0].current_target()] == before, "same block, time left and target: %s vs %s" % [
		[b[0].index, b[0].block_time_left(), b[0].current_target()], before])
	t.check(b[2].ride.laps == [0], "no new laps")
	_free(a)
	_free(b)


func test_block_lines_fold_repeats(t) -> void:
	var block := func(d, w): return {"duration": d, "from": w, "to": w}
	var on: Dictionary = block.call(60, 110.0)
	var off: Dictionary = block.call(120, 55.0)
	var lines := HudFormat.block_lines([block.call(600, 60.0), on, off, on, off, on, off, block.call(300, 50.0)], 200)
	t.check(lines.size() == 3, "warm-up, one folded set, cool-down: got %d lines" % lines.size())
	t.check(lines[1].text == "3 × 1:00 at 220 W, 2:00 at 110 W" and lines[1].segments.size() == 2, "set folded: got %s" % lines[1].text)
	t.check(HudFormat.block_lines([on, off], 200).size() == 2, "no repeat, nothing folded")


func test_free_ride_block_in_template(t) -> void:
	var template := {"id": "free-test", "params": {"free_min": {"default": 20, "min": 10, "max": 60, "step": 5}},
		"blocks": [{"duration": "free_min * 60", "free": true}, {"duration": 600, "power": 90}]}
	var segments := WorkoutLibrary.expand(template, {})
	t.check(segments[0] == {"duration": 1200, "from": 50.0, "to": 50.0, "free": true}, "a free block, as imports: %s" % [segments[0]])
	t.check(not segments[1].has("free"), "other blocks stay plain")
	var m := WorkoutLibrary.metrics(segments.slice(0, 1))
	t.check(is_equal_approx(m.if, 0.5), "a free block counts as 50 %%: IF %.2f" % m.if)


func test_free_ride_sweet_spot(t) -> void:
	var template := WorkoutLibrary.template("free-ride-sweet-spot")
	var segments := WorkoutLibrary.expand(template, {"free_min": 30})
	t.check(segments[1].get("free", false) and segments[1].duration == 1800, "a 30 min free ride after the warm-up")
	t.check(segments.filter(func(s): return s.get("free", false)).size() == 1, "one free ride block")
	t.check(segments[2].from == 90.0 and segments[2].duration == 600, "then 10 min of sweet spot at 90 %")


func test_free_ride_colour_apart(t) -> void:
	var free := WorkoutGraph.block_colour({"duration": 600, "from": 50.0, "to": 50.0, "free": true})
	for zone in WorkoutGraph.ZONES:
		t.check(free != zone[1], "free ride colour differs from zone %s" % zone[1].to_html(false))
	t.check(WorkoutGraph.block_colour({"duration": 600, "from": 50.0, "to": 50.0}) == WorkoutGraph.ZONES[0][1], "an easy block keeps its zone")


func test_free_ride_wave(t) -> void:
	var points := WorkoutGraph._wave(0.0, 100.0, 100.0, 150.0)
	var tops := Array(points).slice(1, points.size() - 1).map(func(p): return p.y)
	t.check(tops.max() - tops.min() > 5.0, "the top ripples: %.1f px" % (tops.max() - tops.min()))
	t.check(absf((tops.max() + tops.min()) / 2.0 - 100.0 * (1.0 - 50.0 / 150.0)) < 1.0, "around 50 %")


func test_built_workout_saved_and_updated(t) -> void:
	t.clean(DIR)
	WorkoutLibrary.store_path = DIR + "/workouts.json"
	JsonFile.write(WorkoutLibrary.store_path, {"favorites": [], "variants": [], "imports": [
		{"id": "import-1", "name": "Old", "segments": [{"duration": 60, "from": 90.0, "to": 90.0}]}]})  # before the editor
	var old := WorkoutLibrary.entries().filter(func(e): return e.id == "import-1")
	t.check(old.size() == 1 and not old[0].built and old[0].layout == [] and old[0].goal == "Imported", "old import loads")
	var flat := WorkoutEdit.flatten([{"times": 2, "blocks": [{"kind": "steady", "duration": 300, "from": 105.0, "to": 105.0}]}])
	var id := WorkoutLibrary.save_built("Mine", flat.segments, flat.layout)
	WorkoutLibrary.set_favorite(id, true)
	var mine: Dictionary = WorkoutLibrary.entries().filter(func(e): return e.id == id)[0]
	t.check(mine.built and mine.goal == "Custom" and mine.layout == flat.layout and mine.duration == 600, "built: %s" % [mine])
	WorkoutLibrary.update_own(id, "Mine v2", [{"duration": 120, "from": 60.0, "to": 60.0}], [])
	var again: Array = WorkoutLibrary.entries().filter(func(e): return e.id == id)
	t.check(again.size() == 1 and again[0].name == "Mine v2" and again[0].favorite and again[0].duration == 120,
		"same id, favourite kept, new blocks")
	WorkoutLibrary.update_own("import-1", "Old edited", [{"duration": 60, "from": 95.0, "to": 95.0}], [])
	var edited: Dictionary = WorkoutLibrary.entries().filter(func(e): return e.id == "import-1")[0]
	t.check(edited.name == "Old edited" and edited.segments[0].from == 95.0 and edited.goal == "Imported", "an import edits in place")
