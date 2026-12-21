extends RefCounted

const ZWO := """<workout_file>
  <name>Coach Intervals</name>
  <workout>
    <Warmup Duration="600" PowerLow="0.50" PowerHigh="0.75"/>
    <IntervalsT Repeat="5" OnDuration="60" OffDuration="60" OnPower="1.20" OffPower="0.50"/>
    <textevent timeoffset="10" message="Go"/>
  </workout>
</workout_file>"""


func _parse(name: String, text: String, ftp := 250) -> Dictionary:
	return WorkoutImport.parse(name, text.to_utf8_buffer(), ftp)


func _block(duration: int, from: float, to := -1.0) -> Dictionary:
	return {"duration": duration, "from": from, "to": from if to < 0 else to}


func test_zwo_intervals(t) -> void:
	var r := _parse("coach.zwo", ZWO)
	var expected := [_block(600, 50.0, 75.0)]
	for i in 5:
		expected.append_array([_block(60, 120.0), _block(60, 50.0)])
	t.check(r.ok and r.name == "Coach Intervals", "read with its name: %s" % [r])
	t.check(r.segments == expected, "ramp then 5 pairs: %s" % [r.segments])


func test_zwo_free_ride(t) -> void:
	var r := _parse("free.zwo", "<workout_file><workout><FreeRide Duration=\"600\"/></workout></workout_file>")
	t.check(r.ok and r.segments == [{"duration": 600, "from": 50.0, "to": 50.0, "free": true}], "a free 600 s block: %s" % [r.segments])


func test_erg_watts(t) -> void:
	var erg := "[COURSE HEADER]\nFTP=200\nMINUTES WATTS\n[END COURSE HEADER]\n[COURSE DATA]\n0\t100\n10\t100\n10\t200\n15\t200\n[END COURSE DATA]\n"
	var r := _parse("a.erg", erg)
	t.check(r.ok and r.segments == [_block(600, 50.0), _block(300, 100.0)], "header FTP: %s" % [r.segments])
	r = _parse("a.erg", erg.replace("FTP=200\n", ""), 200)
	t.check(r.ok and r.segments == [_block(600, 50.0), _block(300, 100.0)] and r.notes.size() == 1, "profile FTP with a note: %s" % [r])


func test_mrc_ramp(t) -> void:
	var r := _parse("b.mrc", "[COURSE HEADER]\nMINUTES PERCENT\n[END COURSE HEADER]\n[COURSE DATA]\n0 50\n5 75\n[END COURSE DATA]")
	t.check(r.ok and r.segments == [_block(300, 50.0, 75.0)], "300 s ramp 50 to 75: %s" % [r.segments])


func test_refused(t) -> void:
	var r := _parse("route.gpx", "<gpx/>")
	t.check(not r.ok and r.message.contains("can't be imported"), "unknown extension: " + r.message)
	r = _parse("empty.erg", "")
	t.check(not r.ok and r.message.contains("no timed steps"), "empty file: " + r.message)
	r = _parse("empty.zwo", "")
	t.check(not r.ok and r.message != "", "empty zwo: " + r.message)


func _fit(steps: Array) -> PackedByteArray:
	var w := FitWriter.new()
	w._message(0, 0, [[0, FitWriter.ENUM, 5]])  # file_id: workout
	w._message(1, 26, [[8, FitWriter.STRING, "Coach FIT"], [6, FitWriter.UINT16, steps.size()]])
	for i in steps.size():
		w._message(2, 27, [[254, FitWriter.UINT16, i]] + steps[i])
	return w._finish()


func _step(ms: int, low: int, duration_type := 0) -> Array:
	return [[1, FitWriter.ENUM, duration_type], [2, FitWriter.UINT32, ms], [3, FitWriter.ENUM, 4], [4, FitWriter.UINT32, 0],
		[5, FitWriter.UINT32, low], [6, FitWriter.UINT32, low]]


func test_fit_repeat(t) -> void:
	var bytes := _fit([_step(300000, 60), _step(120000, 105), _step(120000, 55),
		[[1, FitWriter.ENUM, 6], [2, FitWriter.UINT32, 1], [4, FitWriter.UINT32, 4]]])
	var r := WorkoutImport.parse("w.fit", bytes, 250)
	var expected := [_block(300, 60.0)]
	for i in 4:
		expected.append_array([_block(120, 105.0), _block(120, 55.0)])
	t.check(r.ok and r.name == "Coach FIT", "name from the file: %s" % [r])
	t.check(r.segments == expected, "300 s then 4 pairs: %s" % [r.segments])


func test_fit_watts_zone_and_lap_press(t) -> void:
	var zone := [[1, FitWriter.ENUM, 0], [2, FitWriter.UINT32, 60000], [3, FitWriter.ENUM, 4], [4, FitWriter.UINT32, 2]]
	var r := WorkoutImport.parse("w.fit", _fit([_step(60000, 1250), zone, _step(0xFFFFFFFF, 80, 5)]), 250)
	t.check(r.ok and r.segments == [_block(60, 100.0), _block(60, 65.0), _block(300, 80.0)], "watts+1000, zone 2, lap press: %s" % [r.segments])
	t.check(r.notes.any(func(n): return n.contains("5-minute")), "note for the 5-minute step: %s" % [r.notes])


func test_fit_damaged(t) -> void:
	var bytes := _fit([_step(300000, 60)])
	bytes[20] ^= 0xFF
	var r := WorkoutImport.parse("w.fit", bytes, 250)
	t.check(not r.ok and r.message.contains("damaged"), "CRC mismatch refused: " + r.message)
