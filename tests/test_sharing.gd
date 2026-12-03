extends RefCounted
## Ride card, cookies and demo mode.

const DIR := "user://test/sharing"


func _ride(with_hr: bool) -> Dictionary:
	var ride := RideRecorder.new_ride(1796144700, 200)
	for i in 600:
		RideRecorder.append_sample(ride, {"t": i, "power": 200, "cadence": 90, "speed": 10.0, "hr": 140 if with_hr else null})
	ride.elapsed = 600
	RideMetrics.finalize(ride)
	return ride


func test_png_name(t) -> void:
	t.check(ActivityExport.file_name(1796144700, 60, "png") == "ride-2026-12-01-1805.png", "got " + ActivityExport.file_name(1796144700, 60, "png"))


func test_card_numbers(t) -> void:
	var ride := _ride(true)
	t.check(RideCard.default_selection(ride) == RideCard.DEFAULT, "the report's 4 numbers are chosen first")
	t.check("cookies" in RideCard.numbers(ride), "6 km earns a cookie, so it is offered")
	var five := RideCard.toggle(RideCard.DEFAULT, "avg_hr")
	t.check(five == RideCard.DEFAULT, "a 5th number is refused")
	t.check(RideCard.toggle(RideCard.toggle(RideCard.DEFAULT, "tss"), "avg_hr").size() == 4, "swap one for another")
	t.check(not "avg_hr" in RideCard.numbers(_ride(false)), "no heart rate, not offered")


func test_cookies(t) -> void:
	t.check(RideRewards.count(23400.0) == 4, "23.4 km is 4 cookies")
	t.check(RideRewards.count(4990.0) == 0, "4.99 km is none")
	var hard := []
	hard.resize(10)
	hard.fill(260)
	t.check(RideRewards.is_hard(hard, 200), "130 % FTP is hard")
	var tempo := hard.map(func(_p): return 210)
	t.check(not RideRewards.is_hard(tempo, 200), "105 % is not")
	t.check(RideRewards.is_hard(hard + [null, null], 200), "nulls ignored")


func test_cookie_waits_for_easy(t) -> void:
	t.clean(DIR)
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	rec.start(200)
	var announced := 0
	var notes := []
	for i in 1100:  # 11 km at 10 m/s and 130 % FTP
		rec.set_values({"power": 260, "cadence": 95, "speed": 10.0})
		rec.tick()
		var due := RideRewards.due(rec.ride, announced)
		if due:
			announced = due
			notes.append(due)
	t.check(notes.is_empty(), "no note during the hard effort, got %s" % [notes])
	for i in 12:
		rec.set_values({"power": 120, "cadence": 85, "speed": 10.0})
		rec.tick()
		var due := RideRewards.due(rec.ride, announced)
		if due:
			announced = due
			notes.append(due)
	t.check(notes == [2], "one note for 2 cookies once it eases, got %s" % [notes])
	rec.finish()
	rec.discard_current()
	rec.free()


func test_demo_choices(t) -> void:
	t.clean(DIR)
	var service := TrainerService.new()
	service.devices_path = DIR + "/devices.json"
	service.settings_path = DIR + "/settings.json"
	service.load_settings()
	Demo.prepare("workout", service)
	t.check(Demo.active and WorkoutLibrary.selected.get("template") == Demo.WORKOUT and RouteLibrary.selected == null, "workout demo")
	var minutes: int = WorkoutLibrary.selected.segments.reduce(func(a, s): return a + s.duration, 0) / 60
	t.check(minutes >= 15, "the workout lasts at least 15 min (%d)" % minutes)
	t.check(service.trainer is SimulatedTrainer, "simulated trainer")
	Demo.prepare("climb", service)
	t.check(WorkoutLibrary.selected.is_empty() and RouteLibrary.selected != null and RouteLibrary.selected_id == Demo.CLIMB, "climb demo")
	Demo.prepare("free", service)
	t.check(WorkoutLibrary.selected.is_empty() and RouteLibrary.selected == null, "free ride demo")
	Demo.active = false
	RouteLibrary.selected_id = ""
	service.free()
