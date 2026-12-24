extends RefCounted

const DIR := "user://test/trainer"


## Records what the service sends; tests feed notifications and responses by hand.
class FakeBackend extends BleBackend:
	var writes := []
	var subscriptions := []
	var disconnects := []

	func is_available() -> bool:
		return true

	func subscribe(_id: String, _service: String, characteristic: String) -> void:
		subscriptions.append(characteristic)

	func write(_id: String, _service: String, _characteristic: String, bytes: PackedByteArray) -> void:
		writes.append(bytes)

	func disconnect_device(id: String) -> void:
		disconnects.append(id)

	var connects := []

	func connect_device(id: String) -> void:
		connects.append(id)

	var scans := []

	func scan(kind: String, all := false) -> void:
		scans.append([kind, all])


func _bytes(values: Array) -> PackedByteArray:
	return PackedByteArray(values)


func _service(t, kind := "trainer") -> TrainerService:
	t.clean(DIR)
	var service := TrainerService.new()
	service.devices_path = DIR + "/devices.json"
	service.settings_path = DIR + "/settings.json"
	service.load_settings()
	var backend := FakeBackend.new()
	backend.picks_device = true
	service.attach_backend(backend)
	service.scan(kind)
	return service


func _granted(service: TrainerService) -> void:
	service.backend.device_found.emit("1", "KICKR")
	service.backend.connected.emit("1", PackedStringArray(["1826", "1818"]))
	service.backend.notified.emit("1", "2ad9", _bytes([0x80, 0x00, 0x01]))


func test_indoor_bike_data(t) -> void:
	# flags 0x0044: speed present (bit 0 clear), cadence (bit 2), power (bit 6)
	var v := BleProtocol.parse_indoor_bike_data(_bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))
	t.check(is_equal_approx(v.speed, 9.0) and v.cadence == 90.0 and v.power == 250, "decoded %s" % v)
	t.check(BleProtocol.parse_indoor_bike_data(_bytes([0x44, 0x00, 0xA8])) == {}, "truncated packet decodes nothing")


func test_crank_cadence(t) -> void:
	var a := BleProtocol.parse_power_measurement(_bytes([0x20, 0x00, 0xC8, 0x00, 0x0A, 0x00, 0x00, 0x04]))
	var b := BleProtocol.parse_power_measurement(_bytes([0x20, 0x00, 0xC8, 0x00, 0x0C, 0x00, 0x55, 0x09]))
	t.check(a.power == 200, "power")
	t.check(absf(BleProtocol.crank_cadence(a, b) - 90.0) < 0.1, "2 revs over 1.333 s = 90 rpm, got %s" % BleProtocol.crank_cadence(a, b))
	t.check(BleProtocol.crank_cadence(b, b) == null, "no new crank event")


func test_heart_rate_formats(t) -> void:
	t.check(BleProtocol.parse_heart_rate(_bytes([0x00, 142])) == 142, "8-bit")
	t.check(BleProtocol.parse_heart_rate(_bytes([0x01, 0x2C, 0x01])) == 300, "16-bit")


func test_control_encoding(t) -> void:
	t.check(BleProtocol.target_power(225) == _bytes([0x05, 0xE1, 0x00]), "target power 225 W")
	t.check(BleProtocol.simulation(4.0) == _bytes([0x11, 0, 0, 0x90, 0x01, 40, 51]), "simulation 4 %")


func test_grade_scaling(t) -> void:
	t.check(BleProtocol.trainer_grade(8.0, 0.5) == 4.0, "8 % at default difficulty is 4 %")
	t.check(BleProtocol.trainer_grade(30.0, 1.0) == 20.0, "clamped to 20 %")
	t.check(BleProtocol.trainer_grade(-30.0, 1.0) == -10.0, "clamped to -10 %")
	t.check(is_equal_approx(BleProtocol.trainer_grade(6.0, 1.0, 20.0, 90.0 / 75.0), 7.2), "90 kg on a 75 kg trainer: 7.2 %")
	t.check(BleProtocol.trainer_grade(18.0, 1.0, 12.0) == 12.0, "capped at a 12 % max grade")


func test_spin_down_protocol(t) -> void:
	t.check(BleProtocol.spin_down() == _bytes([0x13, 0x01]), "spin-down start")
	var r := BleProtocol.parse_control_response(_bytes([0x80, 0x13, 0x01, 0x80, 0x0C, 0x10, 0x0E]))
	t.check(r.success and r.op == 0x13 and r.params.decode_u16(0) == 3200 and r.params.decode_u16(2) == 3600, "32.00-36.00 km/h, got %s" % [r])
	t.check(BleProtocol.parse_control_response(_bytes([0x80, 0x13, 0x02])).result == BleProtocol.RESULT_NOT_SUPPORTED, "not supported")
	for value in [1, 2, 3, 4]:
		t.check(BleProtocol.parse_machine_status(_bytes([0x14, value])) == {"op": 0x14, "value": value}, "spin-down status %d" % value)
	t.check(BleProtocol.parse_machine_status(_bytes([0xFF])).op == BleProtocol.STATUS_CONTROL_LOST, "control lost")


func test_physics(t) -> void:
	t.check(RidePhysics.steady_speed(0, 84) == 0.0, "no power, no speed on the flat")
	var v := RidePhysics.steady_speed(200, 84)
	t.check(v > 9.0 and v < 10.5, "200 W is about 33-37 km/h, got %.2f m/s" % v)
	t.check(RidePhysics.steady_speed(200, 84, 8.0) < v / 2.0, "much slower uphill")


func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


func test_simulated_trainer(t) -> void:
	var service := _service(t)
	service.use_simulated()
	var sim: SimulatedTrainer = service.trainer
	t.check(service.gears_active(), "gears in use on the simulated trainer")
	for i in 18:
		RideKeys.apply(1, service, func(_a): pass)  # gears win: shifts, cadence unchanged
	t.check(service.gear == 24 and sim.effort == 0, "harder shifts with gears in use")
	service.gear = 12
	for i in 18:
		sim.add_effort(SimulatedTrainer.EFFORT_STEP)
	service._apply_mode(true)
	var flat := TrainerService.gear_watts(12, 90, service.rider_mass_kg, 0.0)
	t.check(sim.values.cadence == 90 and sim.values.power == flat, "90 rpm in gear 12: the gear's power, got %s" % [sim.values])
	service.shift(1)
	t.check(sim.values.power > flat, "gear 13 gives more power")
	sim.add_effort(1000)
	t.check(sim.effort == 150, "cadence tops out at 150 rpm")
	sim.effort = 70
	sim.set_erg(200)  # direct: the service ramps ERG in over the first seconds
	t.check(sim.values.power == 200 and sim.values.cadence == 70, "ERG reports the target at any cadence")
	service.free()


## Every ride key has a HUD button: − + for the simulated effort and for the trainer-side pair (gear, intensity,
## ERG or level), Camera, and "?". Read from the source, since the ride screen needs the autoloads.
func test_ride_keys_have_buttons(t) -> void:
	var source := FileAccess.get_file_as_string("res://scenes/ride_screen.gd")
	for pair in [["effort", "_effort.bind(-SimulatedTrainer.EFFORT_STEP)", "_effort.bind(SimulatedTrainer.EFFORT_STEP)"], ["pair", "_trainer_side.bind(-1)", "_trainer_side.bind(1)"]]:
		t.check(source.contains('"−", %s' % pair[1]) and source.contains('"+", %s' % pair[2]), "%s has − and +" % pair[0])
	t.check(source.contains('"Camera", camera_pressed.emit') and source.contains('"Keys", _toggle_keys'), "camera and ? buttons")
	t.check(source.contains('"Pause", _toggle_pause') and source.contains('"Lap", Recorder.lap'), "pause and lap buttons")
	t.check(RideKeys.KEYS.map(func(k): return k.action) == ["harder", "easier", "pause", "lap", "camera", "help", "debug"], "no key without a button here (F3 debug view is key-only)")


## Up and Page Up are one "harder" key, Down and Page Down one "easier" key, whatever the trainer.
func test_harder_easier_keys(t) -> void:
	for pair in [[KEY_UP, KEY_PAGEUP, "harder"], [KEY_DOWN, KEY_PAGEDOWN, "easier"]]:
		t.check(RideKeys.action_for(_key(pair[0])) == pair[2] and RideKeys.action_for(_key(pair[1])) == pair[2], "%s keys" % pair[2])
	var held := _key(KEY_PAGEUP)
	held.echo = true
	t.check(RideKeys.action_for(held) == "harder", "holding repeats")
	var question := InputEventKey.new()
	question.pressed = true
	question.unicode = "?".unicode_at(0)
	t.check(RideKeys.action_for(question) == "help", "? opens the key list")
	t.check(RideKeys.action_for(_key(KEY_V)) == "camera", "V changes the camera")
	t.check(RideKeys.action_for(_key(KEY_SPACE)) == "pause" and RideKeys.action_for(_key(KEY_L)) == "lap", "Space pauses, L laps")
	var held_space := _key(KEY_SPACE)
	held_space.echo = true
	t.check(RideKeys.action_for(held_space) == "", "holding Space doesn't toggle pause over and over")
	for entry in RideKeys.KEYS:
		t.check(entry.text != "" and not entry.keys.is_empty() and not RideKeys.key_names(entry).has(""), "%s is listed with text" % entry.action)
	# A real trainer in an ERG workout: the keys act like the HUD's + and −, which change the intensity.
	var service := _service(t)
	_granted(service)
	service.set_mode(TrainerService.Mode.ERG)
	var intensity := [0.0]
	var hud_plus_minus := func(control: String): intensity[0] += 0.05 if control == "plus" else -0.05
	RideKeys.apply(-1, service, hud_plus_minus)
	t.check(is_equal_approx(intensity[0], -0.05), "Page Down in an ERG workout lowers intensity by 5 %")
	# Simulated trainer in ERG: cadence.
	service.use_simulated()
	var sim: SimulatedTrainer = service.trainer
	for keycode in [KEY_UP, KEY_PAGEUP]:
		var before := sim.effort
		RideKeys.apply(1, service, hud_plus_minus)
		t.check(sim.effort == before + 5, "%s adds 5 rpm" % OS.get_keycode_string(keycode))
	# Gears in use: both shift.
	service.set_mode(TrainerService.Mode.SIMULATION)
	var gear := service.gear
	RideKeys.apply(1, service, hud_plus_minus)
	RideKeys.apply(1, service, hud_plus_minus)
	t.check(service.gear == gear + 2 and sim.effort == 10, "Up and Page Up shift gears, cadence unchanged")
	service.free()


## Keys, controller and the HUD pair follow one order: gear, simulated cadence, workout intensity.
func test_harder_easier_target(t) -> void:
	var service := _service(t)
	_granted(service)
	service.set_mode(TrainerService.Mode.SIMULATION)
	t.check(RideKeys.target(service, false) == "gear", "free ride on a controllable trainer: gears")
	service.set_virtual_shifting(false)
	t.check(RideKeys.target(service, false) == "", "switch off: the road's hills, no − + target")
	service.set_virtual_shifting(true)
	service.set_mode(TrainerService.Mode.ERG)
	t.check(RideKeys.target(service, false) == "", "ERG outside a workout has no pair")
	t.check(RideKeys.target(service, true) == "intensity", "workout with ERG on")
	service.use_simulated()
	t.check(RideKeys.target(service, true) == "effort", "simulated rider's cadence before intensity")
	t.check(RideKeys.target(service, true, false) == "intensity", "the HUD pair skips effort")
	# A controller + during a workout on the simulated trainer acts like Up: effort, not intensity.
	var sim: SimulatedTrainer = service.trainer
	var before := sim.effort
	var hud := [""]
	RideKeys.apply(1, service, func(control: String): hud[0] = control)
	t.check(sim.effort == before + 5 and hud[0] == "", "controller + adds 5 rpm")
	service.set_mode(TrainerService.Mode.SIMULATION)
	t.check(RideKeys.target(service, true) == "gear" and RideKeys.target(service, true, false) == "gear", "gears win")
	service.free()


func test_ftms_pairing_and_control(t) -> void:
	var service := _service(t)
	_granted(service)
	var backend: FakeBackend = service.backend
	t.check(service.trainer.controllable and service.trainer.kind_label() == "controllable trainer", "controllable")
	t.check(backend.writes[0] == BleProtocol.request_control() and backend.writes[1] == BleProtocol.start(), "control requested then started")
	t.check(backend.writes.back() == BleProtocol.simulation(0.0, 0.0), "pending flat grade sent once control granted (gears wait for cadence)")
	t.check(service.remembered.trainer.name == "KICKR", "last trainer remembered")
	backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))
	t.check(service.live_values().power == 250, "live power")
	service.free()


func test_power_only(t) -> void:
	var service := _service(t)
	service.backend.device_found.emit("2", "Assioma")
	service.backend.connected.emit("2", PackedStringArray(["1818"]))
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xC8, 0x00]))
	t.check(not service.trainer.controllable and service.trainer.kind_label() == "power only", "power only")
	var v := service.live_values()
	t.check(v.power == 200 and v.speed > 9.0, "speed from flat-road model, got %s" % v.speed)
	service.set_erg(250)
	t.check((service.backend as FakeBackend).writes.is_empty(), "no control commands sent")
	service.free()


func test_disconnect_during_ride(t) -> void:
	var service := _service(t)
	_granted(service)
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	service.recorder = rec
	rec.start(200)
	service.backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	var kinds := []
	service.message.connect(func(_text, kind): kinds.append(kind))
	service._process(0.0)
	rec.tick()
	service.backend.disconnected.emit("1")
	service._process(0.0)
	rec.tick()
	t.check(rec.state == RideRecorder.State.RECORDING, "still recording")
	t.check(rec.ride.samples.power == [250, null], "power absent after disconnect, got %s" % [rec.ride.samples.power])
	t.check(messages == ["KICKR disconnected."], "user told, got %s" % [messages])
	t.check(kinds.back() == "warn", "KICKR disconnected. is warn, got %s" % [kinds])
	rec.free()
	service.free()


func test_control_refused(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	var backend: FakeBackend = service.backend
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	backend.device_found.emit("1", "KICKR")
	backend.connected.emit("1", PackedStringArray(["1826"]))
	t.check(backend.subscriptions.has("2ada"), "machine status subscribed")
	backend.notified.emit("1", "2ad9", _bytes([0x80, 0x00, 0x05]))
	t.check(service.trainer.is_held() and messages == [BleDevice.HELD_TEXT], "user told another app holds it, got %s" % [messages])
	backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))
	t.check(service.live_values().power == 250 and service.trainer.state == "connected", "live data still recorded")
	service.set_mode(TrainerService.Mode.ERG)
	service.set_erg(200)
	backend.writes.clear()
	service._process(0.0)
	now[0] = 9.0
	service._process(0.0)
	t.check(backend.writes.is_empty(), "nothing sent while held, got %s" % [backend.writes])
	now[0] = 10.0
	service._process(0.0)
	t.check(backend.writes == [BleProtocol.request_control()], "control asked again after 10 s, got %s" % [backend.writes])
	backend.notified.emit("1", "2ad9", _bytes([0x80, 0x00, 0x01]))
	t.check(backend.writes.slice(1) == [BleProtocol.start(), BleProtocol.target_power(200)], "start then 200 W, got %s" % [backend.writes])
	t.check(not service.trainer.is_held() and messages.back().contains("ERG is back"), "user told, got %s" % [messages])
	service.free()


func test_control_lost(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	_granted(service)
	var backend: FakeBackend = service.backend
	backend.notified.emit("1", "2ada", _bytes([0xFF]))
	t.check(service.trainer.is_held(), "0xFF moves a granted trainer to held")
	backend.writes.clear()
	service._process(0.0)
	now[0] = 10.0
	service._process(0.0)
	t.check(backend.writes == [BleProtocol.request_control()], "control asked again 10 s later, got %s" % [backend.writes])
	service.free()


func test_calibration(t) -> void:
	var service := _service(t)
	_granted(service)
	var backend: FakeBackend = service.backend
	var texts := []
	service.trainer.calibration_changed.connect(func(text): texts.append(text))
	service.trainer.calibrate()
	t.check(backend.writes.back() == BleProtocol.spin_down(), "spin-down asked")
	backend.notified.emit("1", "2ad9", _bytes([0x80, 0x13, 0x01, 0x80, 0x0C, 0x10, 0x0E]))
	backend.notified.emit("1", "2ada", _bytes([0x14, 0x01]))
	backend.notified.emit("1", "2ada", _bytes([0x14, 0x04]))
	backend.writes.clear()
	backend.notified.emit("1", "2ada", _bytes([0x14, 0x02]))
	t.check(texts == ["", "Speed up to 32–36 km/h", "Stop pedalling", "Calibration done"], "prompts, got %s" % [texts])
	t.check(backend.writes == [BleProtocol.simulation(0.0, 0.0)], "mode resent after success, got %s" % [backend.writes])
	service.trainer.calibrate()
	backend.writes.clear()
	backend.notified.emit("1", "2ad9", _bytes([0x80, 0x13, 0x02]))
	t.check(texts.back() == "This trainer can't be calibrated from the app. Use its maker's app.", "not supported, got %s" % texts.back())
	t.check(backend.writes == [BleProtocol.simulation(0.0, 0.0)], "mode resent after not supported")
	service.trainer.calibrate()
	backend.notified.emit("1", "2ada", _bytes([0x14, 0x03]))
	t.check(texts.back() == "Calibration failed. Try again." and not service.trainer.calibrating, "error")
	service.free()


func test_trainer_details_persist(t) -> void:
	var service := _service(t)
	JsonFile.write(service.settings_path, {"grade_difficulty": 0.5, "virtual_shifting": false})
	service.load_settings()
	t.check(service.trainer_mass_kg == 0.0 and service.max_grade == 20.0 and not service.show_all_devices, "old settings file loads defaults")
	t.check(service.virtual_shifting, "an older build's virtual_shifting false is ignored: on by default")
	service.set_trainer_mass(75.0)
	service.set_max_grade(12.0)
	service.set_show_all_devices(true)
	var again := TrainerService.new()
	again.settings_path = service.settings_path
	again.load_settings()
	t.check(again.trainer_mass_kg == 75.0 and again.max_grade == 12.0 and again.show_all_devices, "kept on the device")
	service.set_trainer_mass(30.0)
	t.check(service.trainer_mass_kg == 0.0, "below 40 kg is Off")
	JsonFile.write(service.settings_path, {"trainer_mass_kg": 500.0, "max_grade": 1.0})
	again.load_settings()
	t.check(again.trainer_mass_kg == 150.0 and again.max_grade == 5.0, "clamped on load")
	_granted(service)
	service.rider_mass_kg = 90.0
	service.set_trainer_mass(75.0)
	service.set_grade_difficulty(1.0)
	service.set_mode(TrainerService.Mode.SIMULATION)
	service.set_road_grade(6.0)
	service.set_mode(TrainerService.Mode.SIMULATION)
	t.check((service.backend as FakeBackend).writes.back() == BleProtocol.simulation(7.2), "7.2 %% sent, got %s" % [(service.backend as FakeBackend).writes.back()])
	service.free()
	again.free()


func test_show_all_devices_scan(t) -> void:
	var service := _service(t)
	var backend: FakeBackend = service.backend
	service.set_show_all_devices(true)
	service.scan("trainer")
	service.scan("hr")
	service.search()
	t.check(backend.scans.slice(-3) == [["trainer", true], ["hr", false], ["any", true]], "trainer and search scans list all, got %s" % [backend.scans])
	service.set_show_all_devices(false)
	service.scan("trainer")
	t.check(backend.scans.back() == ["trainer", false], "filtered when off")
	service.free()


func test_scanning_flag(t) -> void:
	var service := _service(t)
	service.backend.picks_device = false
	service.scan("trainer")
	t.check(service.scanning, "a listing scan sets scanning")
	service.connect_found("5")
	t.check(not service.scanning, "connecting clears it")
	service.backend.picks_device = true
	service.scan("trainer")
	t.check(not service.scanning, "not for a chooser backend")
	service.free()


func test_erg_ramp_from_standstill(t) -> void:
	var service := _service(t)
	var now := [100.0]
	service.clock = func(): return now[0]
	_granted(service)
	service.erg_watts = 200
	service.set_mode(TrainerService.Mode.ERG)
	var backend: FakeBackend = service.backend
	t.check(backend.writes.back() == BleProtocol.target_power(100), "100 W at standstill")
	backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))  # 90 rpm
	service._process(0.0)
	now[0] += 6.0
	service._process(0.0)
	t.check(backend.writes.back() == BleProtocol.target_power(200), "200 W after 6 s, got %s" % [backend.writes.back()])
	service.free()


func test_hr_strap_is_hr_source(t) -> void:
	var service := _service(t)
	_granted(service)
	service.scan("hr")
	service.backend.device_found.emit("3", "HRM")
	service.backend.connected.emit("3", PackedStringArray(["180d"]))
	service.backend.notified.emit("3", "2a37", _bytes([0x00, 150]))
	t.check(service.live_values().hr == 150 and service.heart_rate.display_name == "HRM", "strap heart rate")
	service.free()


func test_grade_difficulty_persists(t) -> void:
	var service := _service(t)
	service.set_grade_difficulty(0.8)
	var again := TrainerService.new()
	again.settings_path = service.settings_path
	again.devices_path = service.devices_path
	again.load_settings()
	t.check(again.grade_difficulty == 0.8, "stored on the device")
	service.free()
	again.free()


func test_native_backend_events(t) -> void:
	t.clean(DIR)
	var service := TrainerService.new()
	service.devices_path = DIR + "/devices.json"
	service.settings_path = DIR + "/settings.json"
	service.remembered = {"trainer": {"id": "AA:BB", "name": "KICKR"}}
	var backend := NativeBleBackend.new()
	backend._native = null  # events are fed by hand; no worker thread in this test
	service.attach_backend(backend)
	service._scan_kind = "trainer"
	var changed := [0]
	service.devices_changed.connect(func(): changed[0] += 1)
	backend.handle_event(["found", "11:22", "Assioma", PackedByteArray()])
	t.check(service.found.get("11:22", {}).get("name") == "Assioma", "found device listed, not auto-connected")
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	backend.handle_event(["unavailable", "", "No Bluetooth adapter found.", PackedByteArray()])
	t.check(backend.unavailable_reason() == "No Bluetooth adapter found." and changed[0] == 1, "unavailable reason kept, screen refreshed")
	backend.handle_event(["failed", "11:22", "timeout", PackedByteArray()])
	t.check(messages == ["Bluetooth: timeout"], "failure shown, got %s" % [messages])
	service.free()


func test_listed_scan_auto_connects_remembered(t) -> void:
	t.clean(DIR)
	var service := TrainerService.new()
	service.devices_path = DIR + "/devices.json"
	service.settings_path = DIR + "/settings.json"
	service.remembered = {"trainer": {"id": "AA:BB", "name": "KICKR"}}
	var backend := FakeConnectBackend.new()  # lists scan results like the desktop backend
	service.attach_backend(backend)
	service.scan("trainer")
	backend.device_found.emit("11:22", "Assioma")
	backend.device_found.emit("AA:BB", "KICKR")
	t.check(backend.connects == ["AA:BB"], "only the remembered trainer connects by itself, got %s" % [backend.connects])
	service.free()


class FakeConnectBackend extends BleBackend:
	var connects := []

	func connect_device(id: String) -> void:
		connects.append(id)


## Stands in for the RoulibrrBle Android singleton.
class FakeAndroidPlugin extends RefCounted:
	var reason := "Bluetooth permission was not granted."
	var scans := []
	var saved := []
	var save_error := ""

	func unavailableReason() -> String:
		return reason

	func scan(kind: String, _all := false) -> void:
		scans.append(kind)

	func poll() -> PackedStringArray:
		return PackedStringArray()

	func saveToDownloads(name: String, _mime: String, bytes: PackedByteArray) -> String:
		saved.append([name, bytes.size()])
		return save_error


func test_android_events(t) -> void:
	var backend := AndroidBleBackend.new()
	backend._plugin = FakeAndroidPlugin.new()
	var got := []
	backend.device_found.connect(func(id, name, rssi, services): got.append(["found", id, name, rssi, services]))
	backend.connected.connect(func(id, services): got.append(["connected", id, services]))
	backend.notified.connect(func(id, c, bytes): got.append(["notified", id, c, bytes]))
	backend.handle_event("found|AA:BB||-58|1826,1818|KICKR | CORE")
	backend.handle_event("connected|AA:BB||1826,1818")
	backend.handle_event("notified|AA:BB|4400a80c|2ad2")
	t.check(got[0] == ["found", "AA:BB", "KICKR | CORE", -58, PackedStringArray(["1826", "1818"])], "name may contain |, got %s" % [got[0]])
	t.check(got[1][2] == PackedStringArray(["1826", "1818"]), "services")
	t.check(got[2][2] == "2ad2" and got[2][3] == PackedByteArray([0x44, 0x00, 0xA8, 0x0C]), "bytes from hex, got %s" % [got[2]])
	backend.free()


func test_android_permission_flow(t) -> void:
	var backend := AndroidBleBackend.new()
	var plugin := FakeAndroidPlugin.new()
	backend._plugin = plugin
	t.check(backend.is_available(), "Connect offered before the permission is asked")
	backend.scan("trainer")
	t.check(plugin.scans.is_empty(), "no scan before permission")
	var failures := []
	backend.failed.connect(func(_id, text): failures.append(text))
	backend.on_permission_result(false)
	t.check(not backend.is_available() and failures.size() == 1 and failures[0].contains("nearby devices"), "refusal explained: %s" % [failures])
	plugin.reason = ""
	backend.scan("trainer")
	backend.on_permission_result(true)
	t.check(plugin.scans == ["trainer"] and backend.is_available(), "scan runs once granted, got %s" % [plugin.scans])
	backend.free()


func test_android_export_message(t) -> void:
	var plugin := FakeAndroidPlugin.new()
	plugin.reason = ""
	var ok := ActivityExport.save_on_android(plugin, "ride-2026-12-01-1805.fit", "fit", PackedByteArray([1, 2, 3]))
	t.check(ok == "Saved to Downloads/ride-2026-12-01-1805.fit" and plugin.saved == [["ride-2026-12-01-1805.fit", 3]], "saved: %s" % ok)
	plugin.save_error = "No space left"
	t.check(ActivityExport.save_on_android(plugin, "x.fit", "fit", PackedByteArray()).contains("No space left"), "error shown")


func test_screen_on_while_riding(t) -> void:
	t.clean(DIR)
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	t.check(not rec.wants_screen_on(), "idle: screen may sleep")
	rec.start(200)
	t.check(rec.wants_screen_on(), "recording: screen on")
	rec.pause()
	t.check(rec.wants_screen_on(), "paused: screen on")
	rec.finish()
	t.check(not rec.wants_screen_on(), "finished: screen may sleep")
	rec.free()


func _controller(t) -> TrainerService:
	var service := _service(t, "controller")
	service.backend.device_found.emit("9", "Zwift Click")
	service.backend.connected.emit("9", PackedStringArray(["0001"]))
	return service


func test_zwift_click_decoding(t) -> void:
	t.check(ZwiftController.actions(_bytes([0x37, 0x08, 0x00, 0x10, 0x01])) == ["shift_up"], "Click + pressed")
	t.check(ZwiftController.actions(_bytes([0x37, 0x08, 0x01, 0x10, 0x00])) == ["shift_down"], "Click − pressed")
	t.check(ZwiftController.actions(_bytes([0x37, 0x08, 0x01, 0x10, 0x01])) == [], "nothing pressed")
	t.check(ZwiftController.actions(_bytes([0x19, 0x08, 0x50])) == null, "battery is not a button message")
	t.check(ZwiftController.actions(_bytes([0x15])) == null, "idle message")


func test_zwift_ride_and_play_decoding(t) -> void:
	# buttonMap 0xFFFFDFFF: only the right shift-down bit (0x2000) is cleared
	t.check(ZwiftController.actions(_bytes([0x23, 0x08, 0xFF, 0xBF, 0xFF, 0xFF, 0x0F])) == ["shift_down"], "Ride right shift down")
	t.check(ZwiftController.actions(_bytes([0x23, 0x08, 0xFF, 0xFF, 0xFF, 0xFF, 0x0F, 0x12, 0x02, 0x08, 0x00])) == [], "Ride idle, paddle message skipped")
	# Play right side (field 1 = 0) with the shoulder (field 6) pressed; left side Y/up (field 2) pressed
	t.check(ZwiftController.actions(_bytes([0x07, 0x08, 0x00, 0x10, 0x01, 0x28, 0x01, 0x30, 0x00])) == ["shift_up"], "Play right shoulder")
	t.check(ZwiftController.actions(_bytes([0x07, 0x08, 0x01, 0x10, 0x00, 0x30, 0x01])) == ["plus"], "Play left up")


func test_zwift_handshake_and_presses(t) -> void:
	var service := _controller(t)
	var backend: FakeBackend = service.backend
	t.check(service.controller is ZwiftController and service.controller.kind_label() == "ride controller", "controller slot")
	t.check(backend.subscriptions == ["0002", "0004"], "button and answer notifications, got %s" % [backend.subscriptions])
	t.check(backend.writes == [_bytes([0x52, 0x69, 0x64, 0x65, 0x4F, 0x6E])], "RideOn written")
	t.check(service.remembered.controller.name == "Zwift Click", "controller remembered")
	var actions := []
	service.control_pressed.connect(func(a): actions.append(a))
	backend.notified.emit("9", "0002", _bytes([0x37, 0x08, 0x00, 0x10, 0x01]))
	backend.notified.emit("9", "0002", _bytes([0x37, 0x08, 0x00, 0x10, 0x01]))
	backend.notified.emit("9", "0002", _bytes([0x37, 0x08, 0x01, 0x10, 0x01]))
	backend.notified.emit("9", "0002", _bytes([0x37, 0x08, 0x01, 0x10, 0x00]))
	t.check(actions == ["shift_up", "shift_down"], "held + counts once, got %s" % [actions])
	backend.notified.emit("9", "0004", _bytes([0x52, 0x69, 0x64, 0x65, 0x4F, 0x6E, 0x02, 0x03]))
	t.check(backend.writes.back() == _bytes([0xFF, 0x04, 0x00]), "Click v2 answer gets the start command")
	service.disconnect_kind("controller")
	t.check(service.controller == null and backend.disconnects == ["9"], "controller disconnected")
	service.free()


func test_controller_slot_refuses_trainer(t) -> void:
	var service := _service(t, "controller")
	service.backend.device_found.emit("1", "KICKR")
	service.backend.connected.emit("1", PackedStringArray(["1826"]))
	t.check(service.controller == null and service.trainer == null, "a trainer is not a controller")
	t.check((service.backend as FakeBackend).disconnects == ["1"], "and is disconnected")
	service.free()


func test_gear_table(t) -> void:
	t.check(is_equal_approx(TrainerService.gear_ratio(1), 0.75) and is_equal_approx(TrainerService.gear_ratio(24), 5.49), "0.75 to 5.49")
	for g in range(2, 25):
		t.check(TrainerService.gear_ratio(g) > TrainerService.gear_ratio(g - 1), "gear %d is harder than %d" % [g, g - 1])
	var flat := TrainerService.gear_watts(12, 90, 84, 0.0)
	t.check(TrainerService.gear_watts(13, 90, 84, 0.0) > flat, "harder gear, more power")
	t.check(TrainerService.gear_watts(12, 90, 84, 6.0) > flat, "climb, more power")
	t.check(TrainerService.gear_watts(12, 0, 84, 0.0) == 0, "no cadence, no power")
	t.check(TrainerService.gear_watts(1, 60, 84, -10.0) == 0, "steep descent never goes negative")
	# gear 12 at 90 rpm: 1.943 x 2.105 m x 1.5 rev/s = 6.14 m/s on the flat
	t.check(flat == roundi(RidePhysics.resistance_power(90 / 60.0 * TrainerService.gear_ratio(12) * 2.105, 84, 0.0)), "road model at the virtual speed")


func test_demo_rider_pedals_hands_off(t) -> void:
	var service := _service(t)
	service.use_simulated()
	service.set_mode(TrainerService.Mode.SIMULATION)
	Demo.start_rider(service, 250)
	var power: int = service.trainer.values.power
	t.check(service.trainer.values.cadence == 85, "pedals at 85 rpm")
	t.check(absf(power - 175) <= 17.5, "about 70 %% of FTP on the flat: %d W" % power)
	service.free()


func test_heavier_rider_harder_gear(t) -> void:
	t.check(TrainerService.gear_watts(12, 90, 90 + 9, 6.0) > TrainerService.gear_watts(12, 90, 60 + 9, 6.0), "90 kg rider needs more on 6 %")
	var service := TrainerService.new()
	t.check(service.bike_kg == 9.0, "bike weight defaults to the generic bike's 9 kg")
	service.free()


func test_virtual_shifting_drives_erg(t) -> void:
	var service := _service(t)
	_granted(service)
	var backend: FakeBackend = service.backend
	service.set_mode(TrainerService.Mode.SIMULATION)
	t.check(service.gears_active() and service.gear == 12, "on by default in simulation, starting in gear 12")
	t.check(service.gears_off_reason() == "", "no off reason while in use")
	t.check(backend.writes.back()[0] == BleProtocol.OP_SIMULATION, "no cadence yet: still the grade")
	backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xFA, 0x00]))  # 90 rpm
	service.shift(1)
	t.check(backend.writes.back() == BleProtocol.target_power(TrainerService.gear_watts(13, 90, service.rider_mass_kg, 0.0)), "gear 13 target")
	for i in 30:
		service.shift(1)
	t.check(service.gear == 24, "top gear stays 24")
	service.set_virtual_shifting(false)
	t.check(not service.gears_active() and service.gears_off_reason() == "switch off", "switch off")
	t.check(backend.writes.back()[0] == BleProtocol.OP_SIMULATION, "switch off: the scaled grade is sent")
	var again := TrainerService.new()
	again.settings_path = DIR + "/settings.json"
	again.load_settings()
	t.check(not again.virtual_shifting and again.grade_difficulty == 0.5, "switch kept beside grade difficulty")
	t.check(JsonFile.read(DIR + "/settings.json").get("gears") == false, "stored under the new gears key")
	again.free()
	service.set_virtual_shifting(true)
	service.set_mode(TrainerService.Mode.ERG)
	t.check(not service.gears_active() and service.gears_off_reason() == "ERG on", "not while ERG is on")
	service.free()
	var none := TrainerService.new()
	t.check(none.gears_off_reason() == "no controllable trainer", "no trainer, no gears")
	none.free()


func _clocked(service: TrainerService) -> Array:
	var now := [0.0]
	service.clock = func() -> float: return now[0]
	return now


func test_power_spike_ignored(t) -> void:
	var service := _service(t)
	service.backend.device_found.emit("2", "Assioma")
	service.backend.connected.emit("2", PackedStringArray(["1818"]))
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xF0, 0x00]))
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xE8, 0xFD]))  # 65 000 W, a negative sint16
	t.check(service.live_values().power == 240, "65 000 W ignored, got %s" % service.live_values().power)
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xB9, 0x0B]))
	t.check(service.live_values().power == 240, "3001 W ignored")
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xB8, 0x0B]))
	t.check(service.live_values().power == 3000, "3000 W kept")
	service.free()


func test_quiet_source(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	service.backend.device_found.emit("2", "Assioma")
	service.backend.connected.emit("2", PackedStringArray(["1818"]))
	t.check(not service.is_quiet(), "not quiet before the first notification")
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	service.recorder = rec
	rec.start(200)
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xC8, 0x00]))
	for second in 10:
		now[0] = second + 1.0
		service._process(0.0)
		rec.tick()
	t.check(service.is_quiet() and service.live_values().power == null, "power absent 3 s after the last notification")
	t.check(rec.state == RideRecorder.State.PAUSED and rec.auto_paused, "ride auto-paused")
	service.backend.notified.emit("2", "2a63", _bytes([0x00, 0x00, 0xC8, 0x00]))
	t.check(not service.is_quiet() and service.live_values().power == 200, "back on the next notification")
	service._process(0.0)
	rec.tick()
	t.check(rec.state == RideRecorder.State.RECORDING, "ride resumed")
	rec.free()
	service.free()


func test_remembered_connect_at_start(t) -> void:
	t.clean(DIR)
	var service := TrainerService.new()
	service.devices_path = DIR + "/devices.json"
	service.settings_path = DIR + "/settings.json"
	var now := _clocked(service)
	var backend := FakeBackend.new()  # lists scan results like the desktop backend
	service.attach_backend(backend)
	service.remembered = {"trainer": {"id": "1", "name": "KICKR"}, "controller": {"id": "3", "name": "Zwift Click"}}
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	service.connect_remembered()
	service._process(0.0)
	t.check(backend.connects == ["1", "3"], "both remembered devices tried at once, with no scan result, got %s" % [backend.connects])
	t.check(backend.scans.back() == ["any", false], "one search so the system learns unpaired devices")
	backend.failed.emit("1", "Bluetooth: That device is no longer in range.")
	backend.failed.emit("3", "Bluetooth: That device is no longer in range.")
	backend.connects.clear()
	now[0] = 3.9
	service._process(0.0)
	t.check(backend.connects.is_empty(), "calm: no new attempt before 4 s")
	now[0] = 4.0
	service._process(0.0)
	t.check(backend.connects == ["1", "3"], "second attempt after 4 s, got %s" % [backend.connects])
	backend.connected.emit("1", PackedStringArray(["1826"]))
	t.check(service.trainer is BleDevice and service.trainer.id == "1", "the paired trainer connects with no user action")
	t.check(messages.is_empty(), "start-up failures and success stay quiet, got %s" % [messages])
	service.use_simulated()
	service.disconnect_kind("controller")
	backend.connects.clear()
	for second in 60:
		now[0] = 5.0 + second
		service._process(0.0)
	t.check(backend.connects.is_empty(), "no attempt once the rider disconnects the slot, got %s" % [backend.connects])
	backend.picks_device = true
	service.connect_remembered()
	t.check(service._reconnect.is_empty(), "the web waits for the rider's click")
	service.free()


func test_calm_reconnection(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	_granted(service)
	var backend: FakeBackend = service.backend
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	backend.connects.clear()  # the first pairing
	backend.disconnected.emit("1")
	var attempts := []
	for second in 600:
		now[0] = second + 1.0
		service._process(0.0)
		while attempts.size() < backend.connects.size():
			attempts.append(second + 1)
			backend.failed.emit("1", "Bluetooth: timed out")
	t.check(attempts.slice(0, 5) == [2, 6, 14, 30, 60], "backoff 2, 4, 8, 16, 30 s, got %s" % [attempts.slice(0, 5)])
	t.check(attempts.size() <= 25, "at most 25 attempts in 10 min, got %d" % attempts.size())
	t.check(messages == ["KICKR disconnected."], "no message per failed attempt, got %s" % [messages])
	service.disconnect_kind("trainer")
	var count: int = backend.connects.size()
	for second in 120:
		now[0] = 601.0 + second
		service._process(0.0)
	t.check(backend.connects.size() == count, "no attempt after the user disconnects")
	service.free()


func test_trainer_reconnects_during_workout(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	_granted(service)
	var backend: FakeBackend = service.backend
	var rec := RideRecorder.new()
	rec.current_path = DIR + "/current.jsonl"
	service.recorder = rec
	rec.start(200)
	var player := WorkoutPlayer.new()
	player.setup("Test", [{"duration": 600, "from": 100.0, "to": 100.0}], 200, service, rec)
	var messages := []
	service.message.connect(func(text, _kind): messages.append(text))
	var kinds := []
	service.message.connect(func(_text, kind): kinds.append(kind))
	var ride := func(seconds: int) -> void:
		for i in seconds:
			now[0] += 1.0
			if service.trainer.state == "connected":
				backend.notified.emit("1", "2ad2", _bytes([0x44, 0x00, 0xA8, 0x0C, 0xB4, 0x00, 0xC8, 0x00]))
			service._process(0.0)
			rec.tick()
	ride.call(60)
	backend.disconnected.emit("1")
	ride.call(20)
	t.check(rec.state == RideRecorder.State.PAUSED and player.elapsed == 63, "paused, workout held at %d s" % player.elapsed)
	t.check(backend.connects.size() >= 1, "reconnection attempted")
	backend.writes.clear()
	backend.connected.emit("1", PackedStringArray(["1826", "1818"]))
	t.check(service.trainer.state == "connected" and service.trainer.display_name == "KICKR", "same trainer back")
	t.check(backend.writes == [BleProtocol.request_control()], "control requested again")
	backend.notified.emit("1", "2ad9", _bytes([0x80, 0x00, 0x01]))
	t.check(backend.writes.back()[0] == BleProtocol.target_power(200)[0] and service.erg_watts == 200,
		"ERG target resent (ramping up from standstill), got %s" % [backend.writes.back()])
	t.check(messages.back() == "KICKR reconnected.", "user told, got %s" % [messages])
	t.check(kinds.back() == "ok", "KICKR reconnected. is ok, got %s" % [kinds])
	ride.call(5)
	t.check(rec.state == RideRecorder.State.RECORDING and player.elapsed == 68, "resumed where it was, at %d s" % player.elapsed)
	player.free()
	rec.free()
	service.free()


func _searching(t) -> TrainerService:
	var service := _service(t)
	service.backend.picks_device = false
	service.search()
	return service


func test_search_lists_every_kind(t) -> void:
	var service := _searching(t)
	var backend: FakeBackend = service.backend
	t.check(backend.scans.back() == ["any", false] and service.scanning, "one scan for every kind")
	backend.device_found.emit("1", "KICKR", -65, PackedStringArray(["1826"]))
	backend.device_found.emit("2", "HRM-Pro", -75, PackedStringArray(["180d"]))
	backend.device_found.emit("3", "Zwift Click", -85, PackedStringArray(["fc82"]))
	backend.device_found.emit("4", "Speaker", -50)  # old callers: no services
	var kinds := service.found_ids().map(func(id): return service.found[id].kind)
	t.check(kinds == ["unknown", "trainer", "hr", "controller"], "kinds by signal, got %s" % [kinds])
	t.check(backend.connects.is_empty(), "nothing connects by itself")
	backend.device_found.emit("5", "Assioma", -55, PackedStringArray(["1818"]))
	var ids := service.found_ids()
	t.check(ids == ["4", "5", "1", "2", "3"], "stronger device inserted at its place, others keep their order, got %s" % [ids])
	service.free()


func test_search_remembered_first_and_stable(t) -> void:
	var service := _searching(t)
	service.remembered = {"hr": {"id": "2", "name": "HRM-Pro"}}
	service.search()
	service.backend.device_found.emit("1", "KICKR", -40, PackedStringArray(["1826"]))
	service.backend.device_found.emit("2", "HRM-Pro", -90, PackedStringArray(["180d"]))
	service.backend.device_found.emit("1", "KICKR", -90, PackedStringArray(["1826"]))  # seen again weaker: no move
	t.check(service.found_ids() == ["2", "1"], "remembered first, got %s" % [service.found_ids()])
	t.check(service.found["1"].rssi == -40, "first sighting kept")
	service.free()


func test_tap_strap_fills_hr_slot(t) -> void:
	var service := _searching(t)
	_granted(service)  # a trainer connected: a strap must not replace it
	service.search()
	service.backend.device_found.emit("3", "HRM-Pro", -60, PackedStringArray(["180d"]))
	service.connect_found("3")
	t.check(not service.scanning and service.found["3"].connecting, "tap stops the search, row connecting")
	service.backend.connected.emit("3", PackedStringArray(["180d"]))
	t.check(service.heart_rate.display_name == "HRM-Pro" and service.trainer.display_name == "KICKR", "strap in the hr slot")
	t.check(not service.found.has("3") and service.remembered.hr.id == "3", "row left the list, strap remembered")
	service.search()
	service.backend.device_found.emit("3", "HRM-Pro", -60, PackedStringArray(["180d"]))
	t.check(not service.found.has("3"), "connected devices are not listed")
	service.free()


func test_power_meter_replaces_trainer(t) -> void:
	var service := _searching(t)
	_granted(service)
	var backend: FakeBackend = service.backend
	service.search()
	backend.device_found.emit("2", "Assioma", -60, PackedStringArray(["1818"]))
	service.connect_found("2")
	backend.connected.emit("2", PackedStringArray(["1818"]))
	t.check(service.trainer.display_name == "Assioma" and "1" in backend.disconnects, "KICKR dropped, got %s" % [backend.disconnects])
	service.free()


func test_unknown_device_refused(t) -> void:
	var service := _searching(t)
	var texts := []
	service.message.connect(func(text, _kind): texts.append(text))
	service.backend.device_found.emit("7", "Speaker", -50)
	service.connect_found("7")
	service.backend.failed.emit("7", "Bluetooth: timeout")
	t.check(not service.found["7"].connecting, "a failed connection leaves the row tappable")
	service.connect_found("7")
	service.backend.connected.emit("7", PackedStringArray())
	t.check(texts.back() == "Speaker is not a trainer, heart rate strap or controller.", "got %s" % [texts])
	t.check(service.trainer == null and "7" in (service.backend as FakeBackend).disconnects, "disconnected")
	service.free()


func test_search_times_out(t) -> void:
	var service := _service(t)
	var now := _clocked(service)
	service.backend.picks_device = false
	service.search()
	now[0] = 29.0
	service._process(0.0)
	t.check(service.scanning, "still searching at 29 s")
	now[0] = 30.0
	service._process(0.0)
	t.check(not service.scanning and service.searched, "stopped after 30 s")
	service.free()


func test_search_on_web_picks_into_slot(t) -> void:
	var service := _service(t)  # chooser backend
	service.search()
	service.backend.device_found.emit("1", "HRM-Pro")
	t.check(service.backend.connects == ["1"], "the chooser's pick connects")
	service.backend.connected.emit("1", PackedStringArray(["180d"]))
	t.check(service.heart_rate != null and service.trainer == null, "into the slot its services fit")
	service.free()


func test_signal_bars(t) -> void:
	var bars := [0, -55, -60, -65, -75, -85].map(TrainerService.signal_bars)
	t.check(bars == [0, 4, 4, 3, 2, 1], "got %s" % [bars])
