extends SceneTree
## Headless check that the ride world builds in stages: godot --headless -s tests/world_load_check.gd
## The world reports rising progress, rides nothing before it is loaded, and can be freed mid-load.

const SENTINEL_GRADE := 99.0

var failures := 0


func _initialize() -> void:
	await process_frame
	var recorder: RideRecorder = root.get_node("Recorder")
	recorder.current_path = "user://tests/world_load/current.jsonl"  # never touch the rider's own ride files
	ClimbBests.dir = "user://tests/world_load"
	DirAccess.make_dir_recursive_absolute(ClimbBests.dir)
	var trainer: TrainerService = root.get_node("Trainer")
	Demo.prepare("climb", trainer)
	Demo.active = false  # a demo ride starts recording by itself
	await _check_stages(recorder, trainer)
	await _check_freed_mid_load()
	await _check_cover()
	_check_reduced_motion()
	print("%d failure(s)" % failures)
	quit(1 if failures else 0)


func _check_stages(recorder: RideRecorder, trainer: TrainerService) -> void:
	trainer.road_grade = SENTINEL_GRADE  # the world must not send a grade before it is loaded
	trainer.trainer.effort = 150  # pedalling all through the load must not start the ride early
	trainer.trainer._update()
	var fractions: Array[float] = []
	var world = load("res://scenes/free_ride.tscn").instantiate()  # untyped: FreeRideWorld names autoloads
	world.load_progress.connect(func(fraction: float, label: String):
		fractions.append(fraction)
		if label.is_empty():
			_fail("stage %.2f has no label" % fraction))
	var done := [false]
	world.loaded.connect(func(): done[0] = true)
	root.add_child(world)
	for i in 600:
		if done[0]:
			break
		if world.distance != 0.0 or recorder.state != RideRecorder.State.IDLE or trainer.road_grade != SENTINEL_GRADE:
			_fail("the ride moved, recorded or sent a grade before loading ended")
			break
		await process_frame
	if not done[0]:
		_fail("never loaded")
	if not world.is_loaded:
		_fail("loaded emitted but is_loaded is false")
	var rises := 0
	for k in range(1, fractions.size()):
		if fractions[k] < fractions[k - 1]:
			_fail("progress went back from %.2f to %.2f" % [fractions[k - 1], fractions[k]])
		elif fractions[k] > fractions[k - 1]:
			rises += 1
	if rises < 6 or fractions.is_empty() or fractions.back() != 1.0:
		_fail("expected at least 6 rising steps ending at 1.0, got %s" % [fractions])
	await process_frame
	if trainer.road_grade == SENTINEL_GRADE:
		_fail("no grade sent once loaded")
	var weight: float = root.get_node("Profile").data.weight_kg
	if not is_equal_approx(trainer.rider_mass_kg, weight + BikeCatalog.weight(RiderLook.load_look().bike)):
		_fail("mass %.1f kg is not the rider weight %.1f kg plus the chosen bike" % [trainer.rider_mass_kg, weight])
	for i in 10:
		await process_frame
	if recorder.state != RideRecorder.State.RECORDING:
		_fail("pedalling did not start the ride once loaded")
	recorder.finish()
	recorder.discard_current()
	trainer.trainer.effort = 0
	trainer.trainer._update()
	world.queue_free()
	await process_frame


func _check_freed_mid_load() -> void:
	var world = load("res://scenes/free_ride.tscn").instantiate()
	var steps := [0]
	world.load_progress.connect(func(_f, _l): steps[0] += 1)
	world.loaded.connect(func(): _fail("a world freed mid-load still emitted loaded"))
	root.add_child(world)
	while steps[0] < 2:
		await process_frame
	world.queue_free()
	for i in 10:
		await process_frame


## With "Reduce motion" on, the bar jumps straight to each value.
func _check_reduced_motion() -> void:
	var profile: Node = root.get_node("Profile")
	var was: bool = profile.data.reduce_motion
	profile.data.reduce_motion = true  # this run only, never saved
	UI._cover_for(self)
	UI._show_progress(0.5, "x")
	if UI._loading_bar.value != 0.5:
		_fail("with reduce motion the bar did not jump to 0.5")
	profile.data.reduce_motion = was


## UI.go keeps its cover, with the route name, up until the world has loaded; a menu screen uncovers at once.
func _check_cover() -> void:
	UI.go(self, "free_ride")
	var cover: ColorRect = UI._cover
	var world = null
	for i in 600:
		await process_frame
		world = current_scene if current_scene and current_scene.has_signal("loaded") else null
		if world and world.is_loaded:
			break
		if world and not cover.visible:
			_fail("the cover lifted before the world loaded")
			return
	if world == null or not world.is_loaded:
		_fail("the ride never loaded through UI.go")
		return
	if not UI._loading.visible or UI._loading_title.text.is_empty():
		_fail("no route name on the loading cover")
	if await _frames_until_uncovered(cover) > 60:
		_fail("the cover stayed up after the world loaded")
	UI.go(self, "history_screen")
	await process_frame
	if UI._loading.visible:
		_fail("loading content shown for a menu screen")
	if await _frames_until_uncovered(cover) > 120:
		_fail("a menu screen did not uncover at once")


func _frames_until_uncovered(cover: ColorRect) -> int:
	for i in 300:
		if not cover.visible:
			return i
		await process_frame
	return 300


func _fail(message: String) -> void:
	failures += 1
	printerr("FAIL: " + message)
