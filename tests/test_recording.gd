extends RefCounted

const DIR := "user://test/rides"


func _recorder(t) -> RideRecorder:
	t.clean(DIR)
	RideHistory.dir = DIR
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(200)
	return rec


func _ride(rec: RideRecorder, seconds: int, values: Dictionary) -> void:
	rec.set_values(values)
	for i in seconds:
		rec.tick()


func test_ten_minutes_without_hr(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 600, {"power": 150, "cadence": 85, "speed": 8.0})
	var ride := rec.finish()
	t.check(ride.samples.t.size() == 600, "600 samples")
	t.check(ride.samples.hr.all(func(v): return v == null), "no heart rate values")
	t.check(is_equal_approx(ride.summary.distance, 4800.0), "distance integrated from speed")
	rec.free()


func test_fast_source_gives_one_sample_per_second(t) -> void:
	var rec := _recorder(t)
	for second in 3:
		for quarter in 4:
			rec.set_values({"power": 100 * second + quarter})  # 4 Hz source
		rec.tick()
	var ride := rec.finish()
	t.check(ride.samples.power == [3, 103, 203], "latest value of each second, got %s" % [ride.samples.power])
	rec.free()


func test_pause_excluded_from_moving_time(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 600, {"power": 200})
	rec.pause()
	_ride(rec, 300, {})
	rec.resume()
	_ride(rec, 600, {})
	var ride := rec.finish()
	t.check(ride.summary.moving_time == 1200, "moving 20 min")
	t.check(ride.summary.elapsed_time == 1500, "elapsed 25 min")
	t.check(ride.pauses == [[600, 900]], "pause recorded, got %s" % [ride.pauses])
	rec.free()


func test_manual_lap(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 600, {"power": 200})
	rec.lap()
	_ride(rec, 1200, {})
	var laps: Array = rec.finish().lap_summaries
	t.check(laps.size() == 2, "two laps")
	t.check(laps[0].moving_time == 600 and laps[1].moving_time == 1200, "10 and 20 min")
	rec.free()


func test_single_lap_by_default(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 60, {"power": 200})
	t.check(rec.finish().lap_summaries.size() == 1, "one lap covering the ride")
	rec.free()


func test_steady_hour_metrics(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 3600, {"power": 200})
	var s: Dictionary = rec.finish().summary
	t.check(is_equal_approx(s.np, 200.0), "NP 200, got %s" % s.np)
	t.check(is_equal_approx(s.if, 1.0), "IF 1.00")
	t.check(is_equal_approx(s.tss, 100.0), "TSS 100, got %s" % s.tss)
	rec.free()


func test_short_ride_has_no_np(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 20, {"power": 200})
	var s: Dictionary = rec.finish().summary
	t.check(s.np == null and s.if == null and s.tss == null, "NP/IF/TSS unavailable under 30 s")
	rec.free()


func test_recovery_after_crash(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 905, {"power": 180, "speed": 9.0})  # 905 s, so the last 5 samples were never flushed
	rec.lap()
	rec.free()  # app closes without finishing
	var next := RideRecorder.new()
	next.current_path = DIR + "/current.jsonl"
	t.check(next.has_unfinished(), "unfinished ride detected")
	var ride := next.recover()
	t.check(ride.summary.moving_time == 900, "about 15 minutes recovered, got %s" % ride.summary.moving_time)
	t.check(RideHistory.save(ride) == OK, "saved into history")
	next.discard_current()
	t.check(not next.has_unfinished(), "in-progress file removed")
	t.check(RideHistory.list().size() == 1 and RideHistory.list()[0].id == ride.id, "listed in history")
	next.free()


func test_history_newest_first_and_delete(t) -> void:
	t.clean(DIR)
	RideHistory.dir = DIR
	for start in [1000, 3000, 2000]:
		var ride := RideRecorder.new_ride(start, 200)
		RideMetrics.finalize(ride)
		RideHistory.save(ride)
	t.check(RideHistory.list().map(func(e): return e.id) == ["3000", "2000", "1000"], "newest first")
	RideHistory.delete("2000")
	t.check(RideHistory.list().map(func(e): return e.id) == ["3000", "1000"], "deleted")
	t.check(RideHistory.load_ride("2000") == null, "file removed")


func test_broken_index_is_rebuilt(t) -> void:
	t.clean(DIR)
	RideHistory.dir = DIR
	var ride := RideRecorder.new_ride(5000, 200)
	RideMetrics.finalize(ride)
	RideHistory.save(ride)
	var bad := FileAccess.open(DIR + "/6000.json", FileAccess.WRITE)
	bad.store_string("{broken")
	bad.close()
	DirAccess.remove_absolute(DIR + "/index.json")
	var index := RideHistory.list()
	t.check(index.size() == 2 and index[0].get("unreadable", false) and index[1].id == "5000", "readable and unreadable rides listed")


func test_time_in_zones(t) -> void:
	var zones := RideMetrics.time_in_zones([100, 100, 150, 200, 250, 400, null], 200)
	t.check(zones == [2, 1, 0, 1, 0, 1, 1], "z1 x2, z2, z4, z6 (125 %%), z7; null skipped, got %s" % [zones])


func test_best_lap(t) -> void:
	var same := [{"distance": 8300.0, "moving_time": 900, "avg_power": 200}, {"distance": 8310.0, "moving_time": 870, "avg_power": 180},
		{"distance": 8295.0, "moving_time": 880, "avg_power": 210}]
	t.check(RideMetrics.best_lap(same) == 1, "fastest of equal-distance laps")
	var blocks := [{"distance": 2000.0, "moving_time": 600, "avg_power": 150}, {"distance": 4000.0, "moving_time": 720, "avg_power": 230}]
	t.check(RideMetrics.best_lap(blocks) == 1, "highest average power when distances differ")
	t.check(RideMetrics.best_lap([same[0]]) == -1, "no best lap with one lap")


func test_target_watts(t) -> void:
	var ride := RideRecorder.new_ride(1000, 200)
	t.check(RideMetrics.target_watts(ride).is_empty(), "a ride without a workout has no target")
	ride.workout = {"name": "W", "segments": [{"duration": 3, "from": 100.0, "to": 100.0}], "start": 2}
	t.check(RideMetrics.target_watts(ride) == [null, null, 200.0, 200.0, 200.0], "target from the workout start, got %s" % [RideMetrics.target_watts(ride)])


func test_steady_ride_zones(t) -> void:
	var power := []
	power.resize(600)
	power.fill(180)  # 90 % FTP: zone 3
	t.check(RideMetrics.time_in_zones(power, 200) == [0, 0, 600, 0, 0, 0, 0], "10 min all in zone 3")


func test_auto_pause_and_resume(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 100, {"power": 200, "cadence": 90})
	_ride(rec, 60, {"power": 0, "cadence": 0})
	t.check(rec.state == RideRecorder.State.PAUSED and rec.auto_paused, "paused by itself")
	t.check(rec.ride.samples.t.size() == 103, "3 still samples kept, none while paused, got %d" % rec.ride.samples.t.size())
	_ride(rec, 1, {"power": 150, "cadence": 0})
	t.check(rec.state == RideRecorder.State.RECORDING and rec.ride.samples.t.size() == 104, "first pedalling tick resumes and records")
	var ride := rec.finish()
	t.check(ride.pauses == [[103, 160]], "one pause, got %s" % [ride.pauses])
	rec.free()


func test_manual_pause_not_resumed_by_pedalling(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 10, {"cadence": 80})
	rec.pause()
	_ride(rec, 10, {"cadence": 80})
	t.check(rec.state == RideRecorder.State.PAUSED and not rec.auto_paused, "still paused")
	rec.finish()
	rec.free()


func test_is_pedalling(t) -> void:
	t.check(RideRecorder.is_pedalling({"power": 120}), "power only counts")
	t.check(RideRecorder.is_pedalling({"power": null, "cadence": 60.0}), "cadence only counts")
	t.check(not RideRecorder.is_pedalling({"power": 0, "cadence": 0.0}), "zeros don't")
	t.check(not RideRecorder.is_pedalling({}), "no data doesn't")


func test_notes_recovered(t) -> void:
	var rec := _recorder(t)
	rec.note("route", "Col de la Madone")
	_ride(rec, 30, {"power": 200})
	rec.note("route_id", "madone")
	rec.note("route_id", "madone-2")
	rec.free()
	var next := RideRecorder.new()
	next.current_path = DIR + "/current.jsonl"
	var ride := next.recover()
	t.check(ride.route == "Col de la Madone" and ride.route_id == "madone-2", "notes applied, last one wins, got %s" % ride.get("route_id"))
	next.free()


func test_old_file_without_notes_recovers(t) -> void:
	t.clean(DIR)
	var file := FileAccess.open(DIR + "/current.jsonl", FileAccess.WRITE)
	file.store_string('{"start":1000,"ftp":200}\n{"t":0,"power":100}\n{"t":1,"power":110}\n')
	file.close()
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	var ride := rec.recover()
	t.check(ride.samples.t == [0, 1] and not ride.has("workout") and not ride.has("trainer"), "plain ride recovered")
	rec.free()


func test_continue_ride(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 100, {"power": 200, "speed": 8.0})
	rec.free()  # crash
	var next := RideRecorder.new()
	next.current_path = DIR + "/current.jsonl"
	next.continue_ride(next.recover())
	t.check(next.state == RideRecorder.State.PAUSED and next.auto_paused, "continues paused")
	_ride(next, 20, {})
	t.check(next.state == RideRecorder.State.PAUSED, "still paused without pedalling")
	_ride(next, 50, {"power": 180, "speed": 8.0})
	var ride := next.finish()
	t.check(ride.samples.t.size() == 150, "earlier and new samples, got %d" % ride.samples.t.size())
	t.check(ride.pauses == [[100, 120]], "the gap is a pause, got %s" % [ride.pauses])
	t.check(is_equal_approx(ride.samples.distance.back(), 1200.0), "distance carries on")
	var again := next.recover()
	t.check(again.samples.t == ride.samples.t and again.pauses == ride.pauses, "the file holds one ride, no duplicated lines")
	next.free()


func test_ramp_ftp(t) -> void:
	var power := []
	power.resize(300)
	power.fill(200)
	for i in range(100, 160):
		power[i] = 325
	power[0] = null  # no power counts as 0
	var ride := {"workout": {"template": "ramp-test"}, "samples": {"power": power}}
	t.check(RideMetrics.best_average(power, 60) == 325.0, "best minute 325 W")
	t.check(RideMetrics.ramp_ftp(ride) == 244, "75 %% of 325 W is 244 W, got %d" % RideMetrics.ramp_ftp(ride))
	t.check(RideMetrics.best_average([null, 100], 2) == 50.0, "null counts as 0")
	ride.samples.power = power.slice(0, 59)
	t.check(RideMetrics.ramp_ftp(ride) == 0, "under 60 s: no estimate")
	t.check(RideMetrics.ramp_ftp({"workout": {"name": "Ramp Test"}, "samples": {"power": power}}) == 0, "not a ramp test")


func test_saved_ride_keeps_template(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 70, {"power": 250, "cadence": 90})
	rec.note("workout", {"name": "My ramp", "template": "ramp-test", "segments": [], "start": 0})
	var ride := rec.finish()
	t.check(RideHistory.save(ride) == OK, "saved")
	var loaded = RideHistory.load_ride(ride.id)
	t.check(loaded.workout.template == "ramp-test" and RideMetrics.ramp_ftp(loaded) == 188, "template kept after save, %s" % [loaded.workout])
	rec.free()


func test_trailing_pause_not_counted(t) -> void:
	var rec := _recorder(t)
	_ride(rec, 100, {"power": 200, "cadence": 90})
	_ride(rec, 400, {"power": 0, "cadence": 0})  # stopped, then sat paused before holding Finish
	var ride := rec.finish()
	t.check(ride.summary.elapsed_time == 103 and ride.pauses.is_empty(), "ends when the rider stopped, got %d %s" % [ride.summary.elapsed_time, ride.pauses])
	rec.free()


func test_save_survives_an_odd_index_entry(t) -> void:
	var rec := _recorder(t)
	JsonFile.write(DIR + "/index.json", [{"id": "old", "start": "2026-12-01T10:00:00"}])
	_ride(rec, 60, {"power": 200, "cadence": 90})
	var ride := rec.finish()
	t.check(RideHistory.save(ride) == OK and RideHistory.list()[0].id == ride.id, "saved and listed first")
	rec.free()
