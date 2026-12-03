class_name GraphicsService
extends Node
## Graphics presets, frame rate measurement, dynamic resolution, the paused-ride frame cap, full screen
## and the web install hint count. Settings live in user://graphics.json.

## Per preset: 3D render scale, scenery multiplier, route chunks built ahead, camera far plane (m), and how far
## from the camera grass grows (m, none on Low).
## shadows: none, "orthogonal" or "pssm2" (two splits), out to shadow_distance (m) in a shadow_atlas (px) square;
## grass: radius (m); clouds: sky cloud layers; detail: "low" or "full" terrain shader.
const PRESETS := {
	"low": {"scale": 0.6, "scenery": 0.4, "ahead": 2, "far": 1200.0, "grass": 0.0, "shadows": "", "shadow_distance": 0.0,
		"shadow_atlas": 0, "clouds": 1, "detail": "low"},
	"medium": {"scale": 0.8, "scenery": 0.7, "ahead": 3, "far": 2000.0, "grass": 30.0, "shadows": "orthogonal",
		"shadow_distance": 40.0, "shadow_atlas": 1024, "clouds": 2, "detail": "full"},
	"high": {"scale": 1.0, "scenery": 1.0, "ahead": 3, "far": 2500.0, "grass": 50.0, "shadows": "pssm2",
		"shadow_distance": 80.0, "shadow_atlas": 2048, "clouds": 2, "detail": "full"},
}
const LEVELS := ["low", "medium", "high"]
const NAMES := {"low": "Low", "medium": "Medium", "high": "High"}
## Adapter names (lower case) of integrated or software graphics, which get Medium.
const INTEGRATED := ["intel", "llvmpipe", "swiftshader", "mali", "adreno", "powervr"]
const SLOW_FPS := 45.0
const FAST_FPS := 55.0
const PAUSED_FPS := 10
const INSTALL_HINT_LAUNCHES := 3

var settings_path := "user://graphics.json"
var settings := {}
## True while the free ride scene is loaded (set by FreeRideWorld).
var in_ride := false:
	set(value):
		in_ride = value
		if value:
			render_scale = current().scale
			_apply_scale()
		_update_cap()
## Frames per second over the last recorded second.
var fps := 0
var render_scale := 1.0
## The low frame rate offer was shown (or answered) in this ride.
var offered := false
var recorder: RideRecorder
var _last_state := RideRecorder.State.IDLE
var _frames := 0
var _time := 0.0
var _last30: Array[int] = []
var _since_step: Array[int] = []
var _ride_frames := 0
var _ride_time := 0.0


func _ready() -> void:
	load_settings()
	watch(get_node("/root/Recorder"))
	if settings.fullscreen and not OS.has_feature("web") and not OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var bench := Bench.requested()
	if bench:
		var node := Bench.new()
		node.preset = bench
		add_child.call_deferred(node)


func watch(rec: RideRecorder) -> void:
	recorder = rec
	_last_state = rec.state
	rec.state_changed.connect(_on_state)


func load_settings() -> void:
	var stored = JsonFile.read(settings_path)
	if not stored is Dictionary:
		stored = {}
	var shown = stored.get("install_hint_shown", 0)
	settings = {"preset": stored.get("preset"), "fps_counter": stored.get("fps_counter") == true,
		"fullscreen": stored.get("fullscreen") == true, "install_hint_shown": int(shown) if shown is float or shown is int else 0}
	if settings.preset not in LEVELS:
		settings.preset = pick(platform_features(), RenderingServer.get_video_adapter_name())
		save()
	render_scale = current().scale


func save() -> void:
	JsonFile.write(settings_path, settings)


func set_value(key: String, value: Variant) -> void:
	settings[key] = value
	save()


func current() -> Dictionary:
	return PRESETS[settings.get("preset", "high") if settings.get("preset") in LEVELS else "high"]


func set_preset(level: String) -> void:
	set_value("preset", level)
	render_scale = current().scale
	_apply_scale()


func set_fullscreen(on: bool) -> void:
	set_value("fullscreen", on)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


static func platform_features() -> Array:
	return ["web", "mobile"].filter(OS.has_feature)


## Low on phones, tablets and the web, Medium on integrated or software graphics, High otherwise.
static func pick(features: Array, adapter: String) -> String:
	if "web" in features or "mobile" in features:
		return LEVELS[0]
	for name in INTEGRATED:
		if adapter.to_lower().contains(name):
			return LEVELS[1]
	return LEVELS[2]


## Scenery models of one kind per chunk of an area at a preset.
static func prop_count(name: String, preset: String, area: String) -> int:
	return maxi(1, roundi(Areas.DEFS[area].props[name][0] * PRESETS[preset].scenery))


## The render scale after the per-second fps values since the last step: down 0.1 after 3 s under 45,
## up 0.1 after 10 s over 55, kept within [half the preset's scale, the preset's scale].
static func next_scale(current_scale: float, fps_window: Array, preset_scale: float) -> float:
	var last3 := fps_window.slice(-3)
	var last10 := fps_window.slice(-10)
	if last3.size() == 3 and last3.all(func(f): return f < SLOW_FPS):
		return maxf(snappedf(current_scale - 0.1, 0.01), preset_scale * 0.5)
	if last10.size() == 10 and last10.all(func(f): return f > FAST_FPS):
		return minf(snappedf(current_scale + 0.1, 0.01), preset_scale)
	return current_scale


static func should_offer(avg30: float, preset: String, already_offered: bool) -> bool:
	return preset != "low" and not already_offered and avg30 > 0.0 and avg30 < SLOW_FPS


## Web only, not installed, and shown on fewer than 3 launches.
static func show_install_hint(is_web: bool, standalone: bool, shown: int) -> bool:
	return is_web and not standalone and shown < INSTALL_HINT_LAUNCHES


func install_hint_due() -> bool:
	var web := OS.has_feature("web")
	var standalone: bool = web and JavaScriptBridge.eval("matchMedia('(display-mode: standalone)').matches") == true
	return show_install_hint(web, standalone, settings.install_hint_shown)


## The average of the last 30 recorded seconds, or 0 before 30 seconds are measured.
func avg30() -> float:
	if _last30.size() < 30:
		return 0.0
	return _last30.reduce(func(a, b): return a + b, 0) / 30.0


## Average frames per second over the recorded time of this ride.
func ride_fps() -> int:
	return roundi(_ride_frames / _ride_time) if _ride_time > 0.0 else 0


func lower_level() -> String:
	return LEVELS[maxi(LEVELS.find(settings.preset) - 1, 0)]


func _process(delta: float) -> void:
	if not in_ride or recorder == null or recorder.state != RideRecorder.State.RECORDING:
		return
	_frames += 1
	_time += delta
	_ride_frames += 1
	_ride_time += delta
	if _time < 1.0:
		return
	fps = roundi(_frames / _time)
	_frames = 0
	_time = 0.0
	_last30.append(fps)
	if _last30.size() > 30:
		_last30.pop_front()
	_since_step.append(fps)
	if _since_step.size() > 10:
		_since_step.pop_front()
	var scale := next_scale(render_scale, _since_step, current().scale)
	if scale != render_scale:
		render_scale = scale
		_since_step.clear()
		_apply_scale()


func _on_state() -> void:
	if _last_state == RideRecorder.State.IDLE and recorder.state == RideRecorder.State.RECORDING:
		offered = false  # a new ride
		_ride_frames = 0
		_ride_time = 0.0
		_last30.clear()
		_since_step.clear()
	_last_state = recorder.state
	_frames = 0
	_time = 0.0
	_update_cap()


## A paused or not yet started ride draws at most 10 frames per second.
func _update_cap() -> void:
	var idle := in_ride and recorder != null and recorder.state != RideRecorder.State.RECORDING
	Engine.max_fps = PAUSED_FPS if idle else 0


func _apply_scale() -> void:
	if is_inside_tree():
		get_tree().root.scaling_3d_scale = render_scale
