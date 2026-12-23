class_name Bench
extends Node
## Benchmark ride: rides Chianti (all four areas) end to end in DURATION seconds at one preset, then prints JSON with the
## peak draw calls and triangles, texture memory and average fps, and fails over the preset's budget.
## Desktop: godot -- --bench=low   Web: index.html?bench=low
## Screenshots instead of a ride: godot -- --bench=high --shots=<dir> [--route=chianti] [--at=3000] [--view=0]
## [--times=morning,golden,night] saves one PNG per time of day at that spot, without the HUD.
## --packs=<dir> rides with the map packs in that folder (none by default, so runs compare); --route may also be the
## absolute path of a .gpx file.
## --hud=1 keeps the HUD and starts recording (to a test file, discarded after); --to=<m> rides there after the
## first shot, to catch HUD cards such as a new area's name.

const ROUTE := "chianti"
const DURATION := 120.0
const WARMUP := 2.0  # first seconds: shaders compile, chunks build
## Per preset: most 3D draw calls and triangles in a frame (visible and shadow passes; the HUD is not counted). Texture memory is capped for all presets.
const BUDGETS := {"low": [150, 300000], "medium": [250, 600000], "high": [350, 1000000]}
const TEXTURE_BUDGET := 64 * 1024 * 1024

var preset: String
var _time := 0.0
var _frames := 0
var _measured := 0.0
var _peak_calls := 0
var _peak_tris := 0
var _areas := {}
var _shot := {}  # the screenshot options, or {} for a benchmark ride
var _shot_frame := 0


## The preset asked for on the command line or in the page URL, or "".
static func requested() -> String:
	var asked := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench="):
			asked = arg.trim_prefix("--bench=")
	if OS.has_feature("web"):
		asked = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('bench') || ''"))
	return asked if asked in BUDGETS else ""


func _ready() -> void:
	var graphics: GraphicsService = get_node("/root/Graphics")  # by path: the test runner has no autoload names
	graphics.settings.preset = preset  # this run only, not saved
	graphics.render_scale = graphics.current().scale
	if not OS.has_feature("web"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # measure headroom, not the screen's rate
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg and not arg.begins_with("--bench="):
			_shot[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	if not _shot.is_empty() and not _shot.has("shots"):
		_shot = {}
	var route: String = ROUTE
	RidePacks.dir = "user://tests/no-packs"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--route="):
			route = arg.trim_prefix("--route=")
		if arg.begins_with("--packs="):
			RidePacks.dir = arg.trim_prefix("--packs=")
	RidePacks._changed()
	Demo.prepare("free", get_node("/root/Trainer"))
	Demo.active = false  # a demo ride starts recording by itself; the bench must never write rides or bests
	ClimbBests.dir = "user://tests/bench"  # and a teleporting ride's climb and sprint times are never bests
	DirAccess.make_dir_recursive_absolute(ClimbBests.dir)
	if route.ends_with(".gpx"):
		RouteLibrary.selected = RouteLibrary.load_file(route)
		RouteLibrary.selected_id = ""
	elif route != "generated":
		RouteLibrary.selected = RouteLibrary.load_route(route)
		RouteLibrary.selected_id = route
	UI.go.call_deferred(get_tree(), "free_ride")


func _process(delta: float) -> void:
	var world = get_tree().current_scene  # untyped: FreeRideWorld names autoloads, which tests don't have
	if world == null or not world.has_method("area_at") or not world.is_loaded:
		return
	Engine.max_fps = 0  # the not-started ride would otherwise idle at 10 fps
	if not _shot.is_empty():
		_screenshots(world)
		return
	_time += delta
	world.distance = minf(world.distance + world.route.distance / DURATION * delta, world.route.distance)
	_areas[world.area_at(world.distance)] = true
	if _time > WARMUP:
		_frames += 1
		_measured += delta
		_peak_calls = maxi(_peak_calls, _info(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		_peak_tris = maxi(_peak_tris, _info(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	if world.distance >= world.route.distance:
		_finish()


## Places the rider, then per time of day lets the world settle for 20 frames and saves the screen.
func _screenshots(world: Node) -> void:
	_shot_frame += 1
	var times: PackedStringArray = _shot.get("times", "morning").split(",")
	var k := _shot_frame / 20 - 1
	if _shot_frame == 1:
		world.distance = float(_shot.get("at", "3000"))
		if _shot.has("hud"):
			var recorder: RideRecorder = get_node("/root/Recorder")
			recorder.current_path = "user://tests/bench/current.jsonl"  # never touch the rider's own ride files
			recorder.start(200)
		for layer in world.find_children("*", "CanvasLayer", false, false):
			layer.visible = _shot.has("hud")
	if _shot.has("to") and _shot_frame == 25:
		world.distance = float(_shot.to)
	if _shot_frame == 2:  # before the first shot settles at frame 19
		for i in int(_shot.get("view", "0")):
			world.next_view()
	if _shot_frame % 20 == 19:
		world._place(true)  # snap the camera instead of its easing
		if not _shot.has("hud"):
			world.set_process(false)  # it runs after this node and would move the camera again
		if _shot.has("sun"):  # --sun=1: look at the sun light, to check the disc lines up with it
			var cam := get_viewport().get_camera_3d()
			cam.look_at(cam.global_position + world._sun.global_basis.z)
	if _shot_frame % 20 == 1 and k + 1 < times.size():
		get_node("/root/Profile").data.time_of_day = times[k + 1]
		world.apply_time_of_day()
	if _shot_frame % 20 == 0 and k < times.size():
		var path := "%s/%s_%s_%s_v%s.png" % [_shot.shots, _shot.get("route", ROUTE).get_file().get_basename(), preset, times[k], _shot.get("view", "0")]
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT " + path)
	if k + 1 >= times.size() and _shot_frame % 20 == 0:
		var recorder: RideRecorder = get_node("/root/Recorder")
		if recorder.state != RideRecorder.State.IDLE:
			recorder.finish()
			recorder.discard_current()
		get_tree().quit()


func _info(what: Viewport.RenderInfo) -> int:
	var view := get_viewport()
	return view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, what) + view.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, what)


func _finish() -> void:
	set_process(false)
	var result := report(preset, _peak_calls, _peak_tris, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),
		_frames / maxf(_measured, 0.001))
	result.areas = _areas.keys()
	result.adapter = RenderingServer.get_video_adapter_name()
	print("BENCH " + JSON.stringify(result))
	get_tree().quit(0 if result.over.is_empty() else 1)


## The JSON result, with the budgets broken in "over".
static func report(level: String, calls: int, tris: int, texture_bytes: int, fps: float) -> Dictionary:
	var over := []
	if calls > BUDGETS[level][0]:
		over.append("draw calls %d > %d" % [calls, BUDGETS[level][0]])
	if tris > BUDGETS[level][1]:
		over.append("triangles %d > %d" % [tris, BUDGETS[level][1]])
	if texture_bytes > TEXTURE_BUDGET:
		over.append("texture memory %d MB > 64 MB" % (texture_bytes / 1048576))
	return {"preset": level, "draw_calls": calls, "triangles": tris, "texture_mb": snappedf(texture_bytes / 1048576.0, 0.1),
		"fps": snappedf(fps, 0.1), "over": over}
