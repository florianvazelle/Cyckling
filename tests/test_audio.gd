extends RefCounted

const DIR := "user://test/audio"


func _audio(t) -> AudioService:
	t.clean(DIR)
	var audio := AudioService.new()
	audio.settings_path = DIR + "/audio.json"
	audio.load_settings()
	return audio


func _music_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))


func test_volumes_kept(t) -> void:
	var audio := _audio(t)
	audio.set_volume("music", 0.3)
	audio.settings = {}
	audio.load_settings()
	t.check(is_equal_approx(audio.settings.music, 0.3), "music still 30 %%")
	t.check(is_equal_approx(_music_db(), linear_to_db(0.3)), "applied to the Music bus")
	audio.free()


func test_mute(t) -> void:
	var audio := _audio(t)
	audio.set_mute(true)
	t.check(AudioServer.is_bus_mute(0), "master muted")
	audio.set_mute(false)
	t.check(not AudioServer.is_bus_mute(0), "unmuted")
	audio.free()


func test_wind_follows_speed(t) -> void:
	t.check(AudioService.wind_amplitude(0.0) == 0.0, "silent when stopped")
	t.check(AudioService.wind_amplitude(12.0) > AudioService.wind_amplitude(5.0), "louder when faster")
	t.check(AudioService.wind_amplitude(30.0) == 1.0, "capped")


func test_ducking(t) -> void:
	var audio := _audio(t)
	var normal := _music_db()
	audio.play_cue("countdown")
	t.check(audio.ducked and _music_db() < normal - 5.0, "music lowered during the cue")
	audio._process(2.0)
	t.check(not audio.ducked and is_equal_approx(_music_db(), normal), "music back after the cue")
	audio.free()


func test_workout_cues(t) -> void:
	var audio := _audio(t)
	var cues := []
	audio.cue_played.connect(func(name): cues.append(name))
	var service := TrainerService.new()
	service.settings_path = DIR + "/settings.json"
	service.devices_path = DIR + "/devices.json"
	service.use_simulated()
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(200)
	rec.set_values({"power": 150, "cadence": 85})  # pedalling, so the ride does not auto-pause
	var player := WorkoutPlayer.new()
	player.setup("Test", [{"duration": 10, "from": 50.0, "to": 50.0}, {"duration": 10, "from": 110.0, "to": 110.0},
		{"duration": 10, "from": 50.0, "to": 50.0}], 200, service, rec)
	audio.watch_workout(player, rec)
	for i in 10:
		rec.tick()
	t.check(cues == ["countdown", "countdown", "countdown", "effort"], "3-2-1 then effort, got %s" % [cues])
	cues.clear()
	for i in 10:
		rec.tick()
	t.check(cues == ["countdown", "countdown", "countdown"], "no effort cue for the easy block, got %s" % [cues])
	cues.clear()
	for i in 10:
		rec.tick()
	t.check(cues == ["complete"], "completion cue only (no countdown before the end), got %s" % [cues])
	for o in [player, rec, service, audio]:
		o.free()


func test_effort_cue_for_hard_first_block(t) -> void:
	var audio := _audio(t)
	var cues := []
	audio.cue_played.connect(func(name): cues.append(name))
	var service := TrainerService.new()
	service.settings_path = DIR + "/settings.json"
	service.devices_path = DIR + "/devices.json"
	service.use_simulated()
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(200)
	rec.set_values({"power": 150, "cadence": 85})  # pedalling, so the ride does not auto-pause
	var player := WorkoutPlayer.new()
	player.setup("Test", [{"duration": 30, "from": 120.0, "to": 120.0}], 200, service, rec)
	audio.watch_workout(player, rec)
	t.check(cues == ["effort"], "effort cue at the start, got %s" % [cues])
	for o in [player, rec, service, audio]:
		o.free()


func test_no_cues_after_workout_freed(t) -> void:
	var audio := _audio(t)
	var service := TrainerService.new()
	service.settings_path = DIR + "/settings.json"
	service.devices_path = DIR + "/devices.json"
	service.use_simulated()
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(200)
	rec.set_values({"power": 150, "cadence": 85})  # pedalling, so the ride does not auto-pause
	var player := WorkoutPlayer.new()
	player.setup("Test", [{"duration": 10, "from": 50.0, "to": 50.0}, {"duration": 10, "from": 60.0, "to": 60.0}], 200, service, rec)
	audio.watch_workout(player, rec)
	player.free()  # leaving the ride screen frees the player
	var cues := []
	audio.cue_played.connect(func(name): cues.append(name))
	for i in 10:
		rec.tick()  # must not touch the freed player
	t.check(cues.is_empty(), "no cue from a freed workout")
	for o in [rec, service, audio]:
		o.free()
