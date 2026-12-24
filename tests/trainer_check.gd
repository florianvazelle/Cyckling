extends SceneTree
## Real-trainer ERG check: godot --headless -s tests/trainer_check.gd (or `just trainer-check`).
## Connects the remembered trainer (user://devices.json), runs ERG steps and prints, every second, target, power and
## cadence. Ride it: about 75 rpm in the first half of each step, about 95 rpm in the second. In working ERG the
## power stays on target at both cadences; power that follows cadence means the trainer ignores the ERG target.
## Records nothing: the Recorder is never started.

const STEPS := [120, 220, 160, 220]  # watts
const STEP_SECONDS := 60
const SETTLE_SECONDS := 10  # left out of the averages: the trainer moves to the new target

var trainer_service


func _initialize() -> void:
	await process_frame
	trainer_service = root.get_node("/root/Trainer")
	for i in 20:  # the native worker reports the adapter a few frames in
		if trainer_service.backend == null or trainer_service.backend.is_available():
			break
		await create_timer(0.25).timeout
	if trainer_service.backend == null or not trainer_service.backend.is_available():
		_finish("Bluetooth is not available: %s" % (trainer_service.backend.unavailable_reason() if trainer_service.backend else "no library, run `just ble`"), 1)
		return
	trainer_service.message.connect(func(text, _kind): print("[app] " + text))
	trainer_service.connect_remembered()
	print("Connecting the remembered trainer %s… pedal gently to wake it up." % trainer_service.remembered.get("trainer", {}))
	var t := 0.0
	while t < 60.0 and not _granted():
		await create_timer(0.5).timeout
		t += 0.5
	var device = trainer_service.trainer
	if device == null or device.state != "connected":
		_finish("No trainer connected after 60 s.", 1)
		return
	print("Connected: %s, control %s" % [device.display_name, device._control])
	if not _granted():
		_finish("The trainer never granted control: ERG commands stay queued.", 1)
		return
	trainer_service.erg_watts = STEPS[0]
	trainer_service.set_mode(TrainerService.Mode.ERG)
	var results := []
	for watts in STEPS:
		trainer_service.set_erg(watts)
		print("\n=== ERG %d W: ~75 rpm now, ~95 rpm at the half ===" % watts)
		var halves := [[], []]
		for second in STEP_SECONDS:
			await create_timer(1.0).timeout
			var v: Dictionary = device.values
			print("t=%2d target %d  power %s  cadence %s  control %s" % [second, watts, v.get("power"), v.get("cadence"), device._control])
			if second == STEP_SECONDS / 2:
				print("--- ~95 rpm now ---")
			if second >= SETTLE_SECONDS and second != STEP_SECONDS / 2 and v.get("power") != null and v.get("cadence"):
				halves[0 if second < STEP_SECONDS / 2 else 1].append(Vector2(v.power, v.cadence))
		for h in halves:
			results.append(_summary(watts, h))
	print("\n=== Summary (one line per half step) ===")
	var bad := 0
	for r in results:
		print(r.text)
		bad += 0 if r.ok else 1
	trainer_service.set_mode(TrainerService.Mode.SIMULATION)  # flat road: lets go of the last ERG target
	_finish("ERG holds the target." if bad == 0 else "%d half step(s) off target: ERG is not holding." % bad, 1 if bad else 0)


func _granted() -> bool:
	var device = trainer_service.trainer
	return device != null and device.state == "connected" and device is BleDevice and device._control == "granted"


## Mean power and cadence of one half step; ok when within 10 % of the target.
func _summary(watts: int, samples: Array) -> Dictionary:
	if samples.is_empty():
		return {"ok": false, "text": "%d W: no samples (not pedalling?)" % watts}
	var sum := Vector2.ZERO
	for s in samples:
		sum += s
	var mean: Vector2 = sum / samples.size()
	var ok := absf(mean.x - watts) <= watts * 0.1
	return {"ok": ok, "text": "%d W  mean %3d W at %3d rpm  (%.2f W/rpm)  %s" % [watts, roundi(mean.x), roundi(mean.y),
		mean.x / mean.y, "ok" if ok else "OFF"]}


func _finish(text: String, code: int) -> void:
	print(text)
	quit(code)
