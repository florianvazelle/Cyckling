class_name FreeRideWorld
extends Node3D
## Rides the selected route: speed physics, simulation grade, recorded positions, and a chunked low-poly world.
## Without a route (indoor rides, workouts) it rides a rolling generated road; indoor rides feel its hills on the trainer, workouts keep their own mode.
## The ride screen is reused as the HUD for Start/Pause/Finish and the summary.

const CHUNK_SAMPLES := Areas.CHUNK_SAMPLES
const KEEP_BEHIND := 1
## The backdrop ring stands this far inside the camera's far plane, behind every distant peak (Scenery.PEAK_MARGIN).
const BACKDROP_INSET := 50.0
const FAR_KEEP := 300.0  # far ground tiles are freed this far past the far plane, so one at the edge isn't rebuilt
const RIDGE_EASE := 10.0  # seconds for the backdrop to turn from rolling hills to mountains, or back
const ROAD_HALF_WIDTH := 3.0
const ROAD_COLOR := Color(0.3, 0.3, 0.3)
## Camera views, cycled with V (RideKeys) or the HUD's Camera button: [name, back, up, side, look ahead (0: at the rider)].
const VIEWS := [["Far", 7.0, 3.0, 0.0, 25.0], ["Close-up", 3.5, 1.6, 0.0, 15.0], ["Side", 0.0, 1.4, 5.0, 0.0],
	["First person", 0.0, 1.6, 0.0, 25.0], ["Back view", -6.0, 2.5, 0.0, 0.0], ["Helicopter", 25.0, 40.0, 0.0, 30.0]]
const FIRST_PERSON := 3
## Share of the loading bar reached at the end of each build stage; props and chunks fill in between.
const LOAD_SETUP := 0.05
const LOAD_PROPS := 0.55
const LOAD_RIDERS := 0.65
const LOAD_HUD := 0.75
const LOAD_CHUNKS := 0.95
const PROPS_PER_FRAME := 4
## Frames drawn behind the loading cover before it lifts, so the first visible frames don't stall on shader compiles.
const WARMUP_FRAMES := 3

## The world builds over several frames so the loading cover (UI.go) can show progress; nothing rides until loaded.
signal load_progress(fraction: float, label: String)
signal loaded

var route: Route
var is_loaded := false
var _areas: Array[String]  # one per chunk
var generated := false
var distance := 0.0
var speed := 0.0
var _far := {}  # Vector2i -> far ground tile (FarGround), or null where no pack has it
var _chunks := {}
var _near := {}  # chunk index -> whether it has full detail
var _meshes := {}
var _far_meshes := {}  # kind -> its "_far" model, for kinds that have one
var _villages := []  # Areas.villages(route)
var _in_village := PackedByteArray()  # 1 for each sample inside a village
var _kerb: StandardMaterial3D  # village kerbs and sidewalks
var _road: ShaderMaterial  # shared by every chunk's road, which draws its own lines
var _terrain: ShaderMaterial  # shared by every chunk's ground
var _rider: RiderRig
var _camera: Camera3D
var _cam_offset := Vector3.ZERO  # eased camera position relative to the rider
var _hud: Control
var _finished := false
var _view := 0
var _env: Environment
var _sun: DirectionalLight3D
var _headlight: OmniLight3D
var _backdrop: MeshInstance3D
var _ridge_shape := 0.0
var _climb := {}  # the climb the rider is on, or {}
var _climb_seconds := 0
var _climb_timed := false  # entered from its start, so its time can be a best
var _sprints = null  # this ride's sprints, set once it starts
var _sprint := {}  # the sprint being ridden, or {}
var _sprint_clock := 0.0  # recorded seconds since its start
var _sprint_sample := 0  # sample index at its start
var _sprint_timed := false  # entered from its start, so its time can be a best
var _rival: RiderRig
var _feel: RideFeel
var _rival_distance := 0.0
var _rival_speed := 0.0
var _rival_time := -1.0  # the sprint clock when the rival crossed the line, or -1


func _ready() -> void:
	Graphics.in_ride = true
	route = RouteLibrary.selected
	generated = route == null
	if generated:  # selected stays null, so the HUD keeps its workout or indoor-ride controls
		route = Route.generated(randi())
	if not await _step(0.0, tr("Setting up")):
		return
	_areas = Areas.along(route)
	_villages = Areas.villages(route)
	_in_village.resize(route.pos.size())
	for v in _villages:
		for i in range(v.start, v.end + 1):
			_in_village[i] = 1
	_kerb = StandardMaterial3D.new()
	_kerb.vertex_color_use_as_albedo = true  # gutter, kerb stone and paving tones, from _kerb_color
	_kerb.albedo_texture = load("res://assets/textures/asphalt_grain.png")  # concrete grain
	_kerb.uv1_scale = Vector3(2, 2, 1)
	_kerb.cull_mode = BaseMaterial3D.CULL_DISABLED  # the kerb face is vertical, so its winding is not checked
	_build_environment()
	_terrain = ShaderMaterial.new()
	_terrain.shader = load("res://assets/shaders/terrain%s.gdshader" % ("_low" if Graphics.current().detail == "low" else ""))
	_terrain.set_shader_parameter("layers", load("res://assets/textures/terrain.png"))
	_terrain.set_shader_parameter("macro", load("res://assets/textures/macro.png"))
	_terrain.set_shader_parameter("fade_far", Graphics.current().far)
	_road = ShaderMaterial.new()
	_road.shader = load("res://assets/shaders/road.gdshader")
	_road.set_shader_parameter("asphalt", ROAD_COLOR)
	_road.set_shader_parameter("grain", load("res://assets/textures/asphalt_grain.png"))
	_road.set_shader_parameter("wear", load("res://assets/textures/road_wear.png"))
	var names: Array = Areas.prop_names() + Scenery.VILLAGE_KINDS + ["km_marker", "grass_tuft"]
	for k in names.size():
		if k % PROPS_PER_FRAME == 0 and not await _step(lerpf(LOAD_SETUP, LOAD_PROPS, float(k) / names.size()), tr("Loading scenery")):
			return
		var name: String = names[k]
		_meshes[name] = Scenery.mesh_of(load("res://assets/models/%s.glb" % name))
		if ResourceLoader.exists("res://assets/models/%s_far.glb" % name):
			_far_meshes[name] = Scenery.mesh_of(load("res://assets/models/%s_far.glb" % name))
	Scenery.material("grass").set_shader_parameter("grass_radius", Graphics.current().grass)
	if not await _step(LOAD_PROPS, tr("Getting the riders ready")):
		return
	_rider = RiderRig.new()
	var look := RiderLook.load_look()
	RiderLook.apply(look, _rider)
	Trainer.bike_kg = BikeCatalog.weight(look.bike)  # read once: the record lives on disk
	add_child(_rider)
	if Graphics.current().shadows == "":  # no sun shadows: a soft contact patch grounds the rider
		_rider.add_child(_blob_shadow())
	_headlight = OmniLight3D.new()  # keeps the road visible at night; not the rider's child, as first person hides the rider
	_headlight.omni_range = 25.0
	_headlight.light_energy = 2.0
	add_child(_headlight)
	_rival = RiderRig.new()
	for mesh: MeshInstance3D in _rival.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_surface_override_material_count():  # see-through copies; the compatibility renderer ignores instance transparency
			var see_through := mesh.get_active_material(i).duplicate() as BaseMaterial3D
			see_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			see_through.albedo_color.a = 0.4
			mesh.set_surface_override_material(i, see_through)
	_rival.visible = false
	add_child(_rival)
	apply_time_of_day()
	_camera = Camera3D.new()
	_camera.far = Graphics.current().far
	add_child(_camera)
	_backdrop = _build_backdrop(_camera.far - BACKDROP_INSET)
	add_child(_backdrop)
	apply_time_of_day()  # again, now that the backdrop exists
	_feel = RideFeel.new()
	add_child(_feel)
	_feel.setup(_camera, Graphics.settings.preset == "low")
	if not await _step(LOAD_RIDERS, tr("Getting the riders ready")):
		return
	if not generated or WorkoutLibrary.selected.is_empty():  # a workout's player sets ERG or simulation itself
		Trainer.set_mode(TrainerService.Mode.SIMULATION)
	_build_hud()  # after the mode
	Recorder.ticked.connect(_on_tick)
	var recorded: Array = Recorder.ride.get("samples", {}).get("distance", [])
	if Recorder.state != RideRecorder.State.IDLE and recorded:  # continuing an interrupted ride
		distance = minf(recorded.back(), route.distance)
	var wanted := _wanted_chunks()
	for k in wanted.size():
		if not await _step(lerpf(LOAD_HUD, LOAD_CHUNKS, float(k) / wanted.size()), tr("Building the road")):
			return
		_chunks[wanted[k]] = _build_chunk(wanted[k])
	_place(true)
	if not await _step(LOAD_CHUNKS, tr("Almost there")):
		return
	for i in WARMUP_FRAMES:  # drawn behind the cover
		await get_tree().process_frame
		if not is_inside_tree():
			return
	Audio.set_ambient(true)
	is_loaded = true
	_hud.process_mode = Node.PROCESS_MODE_INHERIT
	load_progress.emit(1.0, tr("Almost there"))
	loaded.emit()


## Reports progress and gives the cover a frame to show it. False if the world left the tree meanwhile.
func _step(fraction: float, label: String) -> bool:
	load_progress.emit(fraction, label)
	await get_tree().process_frame
	return is_inside_tree()


## Chunk indexes around the rider: KEEP_BEHIND behind, the preset's "ahead" in front.
func _wanted_chunks() -> Array[int]:
	var current := int(route.index_at(distance)) / CHUNK_SAMPLES
	var wanted: Array[int] = []
	for c in range(current - KEEP_BEHIND, current + Graphics.current().ahead + 1):  # read each time, so a preset change reaches the chunks still to build
		if c >= 0 and c * CHUNK_SAMPLES < route.pos.size() - 1:
			wanted.append(c)
	return wanted


func _exit_tree() -> void:
	Graphics.in_ride = false
	Demo.active = false
	RouteLibrary.selected = null
	RouteLibrary.selected_id = ""
	Audio.set_ambient(false)


func _process(delta: float) -> void:
	if not is_loaded:
		return
	if Recorder.state == RideRecorder.State.RECORDING and not _finished:
		var power = Trainer.live_values().power
		speed = RidePhysics.step(speed, power if power != null else 0.0, Trainer.rider_mass_kg, route.grade_at(distance), delta)
		distance = minf(distance + speed * delta, route.distance)
	elif Recorder.state == RideRecorder.State.PAUSED:
		speed = 0.0
	_place(false, delta)
	_animate(delta)
	_ease_ridges(delta)
	Trainer.set_road_grade(route.grade_at(distance))  # only sent to the trainer in simulation mode
	_hud.update_grade(route.grade_at(distance), route.ele_at(distance), route.climbed_at(distance))  # generated roads too
	# Runs after the trainer service in the tree, so this speed replaces its flat-road estimate.
	if generated:
		Recorder.set_values({"speed": speed})
		return
	var lat_lon := route.lat_lon_at(distance)
	Recorder.set_values({"speed": speed, "lat": lat_lon.x, "lon": lat_lon.y, "alt": route.ele_at(distance)})
	_update_route_panel()
	_update_climb()
	_update_sprint(delta)
	if distance >= route.distance and Recorder.state == RideRecorder.State.RECORDING and not _finished:
		_finished = true
		_hud.finish_ride(tr("Route complete."))


func _place(snap: bool, delta := 0.0) -> void:
	var at := route.position_at(distance)
	var dir := route.direction_at(distance)
	_rider.global_transform = Transform3D(Basis.looking_at(-dir), at)  # the model faces +Z
	_headlight.global_position = _rider.global_transform * Vector3(0, 2.0, 2.0)
	var view: Array = VIEWS[_view]
	# On the road behind (or ahead), so the eye follows bends and grades instead of cutting across them.
	var eye: Vector3 = route.position_at(distance - view[1]) + Vector3.UP * view[2] + dir.cross(Vector3.UP) * view[3]
	if _rival.visible:
		_rival.global_transform = Transform3D(Basis.looking_at(-route.direction_at(_rival_distance)),
			route.position_at(_rival_distance) + dir.cross(Vector3.UP) * 1.0)
	# Eases the offset from the rider, not the position, so a moving rider is never trailed; the same at any frame rate.
	_cam_offset = eye - at if snap else _cam_offset.lerp(eye - at, 1.0 - exp(-10.0 * delta))
	_camera.global_position = at + _cam_offset
	_camera.look_at((route.position_at(distance + view[4]) if view[4] > 0.0 else at) + Vector3.UP * 1.0)
	if _backdrop:
		_backdrop.global_position = _camera.global_position  # the horizon stays at eye height
		if snap:
			_ease_ridges(RIDGE_EASE)
	var current := int(route.index_at(distance)) / CHUNK_SAMPLES
	var wanted := _wanted_chunks()
	for c in wanted:
		if not _chunks.has(c):
			_chunks[c] = _build_chunk(c)
	for c in _chunks.keys():
		if c not in wanted:
			_chunks[c].queue_free()
			_chunks.erase(c)
			_near.erase(c)
		elif _near.get(c) != Scenery.near(c, current):
			_near[c] = Scenery.near(c, current)
			_set_detail(_chunks[c], _near[c])
	if Terrain.has_real(route):
		_place_far(snap)


## Real ground out to the far plane round the camera: every tile at once on a snap, then one a frame.
func _place_far(snap: bool) -> void:
	for key in FarGround.keys_near(_camera.global_position, _camera.far):
		if not _far.has(key):
			_far[key] = FarGround.build(route, _areas, key, _terrain)
			if _far[key]:
				add_child(_far[key])
			if not snap:
				break
	var around := FarGround.keys_near(_camera.global_position, _camera.far + FAR_KEEP)
	for key in _far.keys():
		if key not in around:
			if _far[key]:
				_far[key].queue_free()
			_far.erase(key)


## The area at a distance along the route.
func area_at(d: float) -> String:
	return _areas[mini(int(route.index_at(d)) / CHUNK_SAMPLES, _areas.size() - 1)]


func next_view() -> void:
	_view = (_view + 1) % VIEWS.size()
	_rider.visible = _view != FIRST_PERSON
	_place(true)
	_hud.flash(tr(VIEWS[_view][0]))


## Legs, cranks and wheels from the live ride; camera feedback after the camera is placed.
func _animate(delta: float) -> void:
	var v := Trainer.live_values()
	var ftp: float = Profile.data.ftp_w
	var stopped := Recorder.state != RideRecorder.State.RECORDING  # not started, paused or auto-paused: a foot down
	_rider.update(delta, v.cadence, speed, v.power, ftp, route.grade_at(distance), stopped)
	if _rival.visible:
		_rival.update(delta, null, _rival_speed, 1.5 * ftp, ftp, route.grade_at(_rival_distance), stopped)
	_feel.reduce_motion = Profile.data.reduce_motion
	_feel.update(delta, speed, (v.power if v.power != null else 0.0) / ftp)


## A success moment (summit, personal best, finished workout): an arm up and confetti.
func celebrate() -> void:
	_rider.celebrate()
	_feel.celebrate(_rider.global_position)


## Sky, sun and light for the profile's time of day; at night the rider's headlight comes on.
func apply_time_of_day() -> void:
	var look := SkyPalette.look(Profile.data.time_of_day)
	var sky := _env.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("zenith_color", look.zenith)
	sky.set_shader_parameter("horizon_color", look.horizon)
	sky.set_shader_parameter("ground_color", look.ground)
	sky.set_shader_parameter("sun_color", look.sun_color)
	sky.set_shader_parameter("sun_size", look.sun_size)
	sky.set_shader_parameter("sun_glow", minf(look.sun_energy, 1.0))
	sky.set_shader_parameter("cloud_lit", look.cloud_lit)
	sky.set_shader_parameter("cloud_shade", look.cloud_shade)
	_env.fog_light_color = SkyPalette.fog_color(Profile.data.time_of_day)
	_terrain.set_shader_parameter("horizon_color", look.horizon)  # the ground's outer edge fades into it
	_env.fog_density = look.fog_density
	_env.ambient_light_color = look.ambient
	_env.ambient_light_energy = look.ambient_energy
	_sun.rotation_degrees = look.sun_rotation
	_sun.light_color = look.sun_color
	_sun.light_energy = look.sun_energy
	_headlight.visible = Profile.data.time_of_day == "night"
	if _backdrop:
		_backdrop.material_override.set_shader_parameter("horizon_color", look.horizon)
		_backdrop.material_override.set_shader_parameter("land_color", look.ground * 0.5)


## The distant ridges: an open ring of 64 segments round the camera, its UV.x running once round it.
func _build_backdrop(radius: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 64
	for k in segments + 1:
		var a := TAU * k / segments
		for y in [-0.05 * radius, 0.15 * radius]:  # from below the horizon to above the tallest ridge
			st.set_uv(Vector2(float(k) / segments, 0.0))
			st.add_vertex(Vector3(sin(a) * radius, y, cos(a) * radius))
	for k in segments:
		for v in [0, 2, 1, 1, 2, 3]:
			st.add_index(2 * k + v)
	var ring := MeshInstance3D.new()
	ring.mesh = st.commit()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/backdrop.gdshader")
	material.set_shader_parameter("ridges", load("res://assets/textures/ridges.png"))
	material.set_shader_parameter("radius", radius)
	ring.material_override = material
	return ring


## Eases the backdrop toward mountain ridges in mountain areas and rolling hills elsewhere.
func _ease_ridges(delta: float) -> void:
	var target := 1.0 if area_at(distance) == "mountain" else 0.0
	_ridge_shape = move_toward(_ridge_shape, target, delta / RIDGE_EASE)
	_backdrop.material_override.set_shader_parameter("ridge_shape", _ridge_shape)


## Climb card while on a climb; at its top the climb time is recorded as a best and shown on the summit card.
func _update_climb() -> void:
	var climb := {}
	for c in route.climbs():
		if distance >= c.start and distance < c.end:
			climb = c
	if climb != _climb:
		_change_climb(climb)
	_hud.show_climb(_climb, distance, _climb_seconds)


func _change_climb(climb: Dictionary) -> void:
	if _climb_timed and distance >= _climb.end:
		var result := ClimbBests.record(ClimbBests.key(route.name, _climb.start), _climb_seconds)
		_hud.show_summit(_climb_seconds, result.best, result.new_best)
		celebrate()
	_climb = climb
	_climb_seconds = 0
	_climb_timed = not climb.is_empty() and distance - climb.start < 50.0  # joined part way: not timed for a best


## Sprint card from 500 m before a sprint; during it a rival rides at 150 % FTP; at the line the result card.
func _update_sprint(delta: float) -> void:
	if Recorder.state == RideRecorder.State.IDLE:
		return
	if _sprints == null:  # the seed is kept with the ride, so a continued ride gets the same sprints
		if not Recorder.ride.has("sprint_seed"):
			Recorder.note("sprint_seed", randi())
		_sprints = route.sprints(int(Recorder.ride.sprint_seed))
	if _sprint.is_empty():
		var next := {}
		for s in _sprints:
			if next.is_empty() and s.end > distance:
				next = s
		if next.is_empty() or next.start - distance > 500.0:
			_hud.show_sprint("")
			return
		if distance < next.start:
			_hud.show_sprint(HudFormat.sprint_line(next.length, next.start - distance, next.end - distance, 0, 0.0))
			return
		_start_sprint(next)
	if Recorder.state == RideRecorder.State.RECORDING:
		_sprint_clock += delta
		_rival_speed = RidePhysics.step(_rival_speed, 1.5 * Profile.data.ftp_w, Trainer.rider_mass_kg,
			route.grade_at(_rival_distance), delta)
		_rival_distance += _rival_speed * delta
		if _rival_time < 0.0 and _rival_distance >= _sprint.end:
			_rival_time = _sprint_clock
	else:
		_rival_speed = 0.0  # stops like the rider, so both restart from standing
	if distance >= _sprint.end:
		_end_sprint()
	else:
		_hud.show_sprint(HudFormat.sprint_line(_sprint.length, 0.0, _sprint.end - distance, int(_sprint_clock),
			distance - _rival_distance))


func _start_sprint(sprint: Dictionary) -> void:
	_sprint = sprint
	_sprint_clock = 0.0
	_sprint_sample = Recorder.ride.samples.t.size()
	_sprint_timed = distance - sprint.start < 20.0  # joined part way: not timed for a best
	_rival_distance = distance
	_rival_speed = speed
	_rival_time = -1.0
	_rival.visible = true


func _end_sprint() -> void:
	var power: Array = Recorder.ride.samples.power.slice(_sprint_sample).filter(func(p): return p != null)
	var avg: int = roundi(power.reduce(func(a, p): return a + p, 0.0) / power.size()) if power else 0
	var peak: int = roundi(power.max()) if power else 0
	# The rival may not be there yet: its time to the line at its current speed.
	var rival_time: float = _rival_time if _rival_time >= 0.0 \
		else _sprint_clock + (_sprint.end - _rival_distance) / maxf(_rival_speed, 1.0)
	var seconds := roundi(_sprint_clock)
	var key := str(_sprint.length)
	var result: Dictionary = ClimbBests.record(key, seconds, "sprints.json") if _sprint_timed \
		else {"best": ClimbBests.best(key, "sprints.json"), "new_best": false}
	_hud.show_sprint("")
	_hud.show_sprint_result(HudFormat.sprint_result(seconds, avg, peak, rival_time - _sprint_clock, result.best, result.new_best))
	if result.new_best:
		celebrate()
	_sprint = {}
	_rival.visible = false


## Counts recorded seconds only, so pauses (and auto-pauses) never add to the climb time.
func _on_tick() -> void:
	if not _climb.is_empty():
		_climb_seconds += 1


func _update_route_panel() -> void:
	_hud.update_route(tr("%s · %s done") % [route.name, Profile.format_distance(distance)], distance)


func _build_environment() -> void:
	var sky := ShaderMaterial.new()  # colours come from apply_time_of_day
	var layers := "low" if Graphics.current().clouds == 1 else "high"  # read once, so no recompile mid-ride
	sky.shader = load("res://assets/shaders/sky_%s.gdshader" % layers)
	sky.set_shader_parameter("cloud_noise", load("res://assets/textures/cloud_noise.tres"))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	# Ambient from the palette, not the sky's radiance, so drifting clouds never re-render a cubemap.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15  # the stylized, colourful lift
	env.fog_enabled = true
	env.fog_sun_scatter = 0.25  # warm haze toward the sun
	env.fog_sky_affect = 0.0  # the sky shader draws its own horizon haze
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_env = env
	_sun = DirectionalLight3D.new()
	_apply_shadows(_sun, Graphics.current())
	add_child(_sun)


## A soft dark oval under the bike: one flat alpha-blended quad, darkest under the wheels' midpoint.
static func _blob_shadow() -> MeshInstance3D:
	var fade := Gradient.new()
	fade.set_color(0, Color(0, 0, 0, 0.75))
	fade.set_color(1, Color(0, 0, 0, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.08)  # the fade ends inside the quad, so no edge shows
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 2.0)  # across and along the bike, which faces +Z
	quad.orientation = PlaneMesh.FACE_Y
	var blob := MeshInstance3D.new()
	blob.name = "BlobShadow"
	blob.mesh = quad
	blob.material_override = material
	blob.position.y = 0.07  # 2 cm above the asphalt, which the road grid lifts 0.05 m over the route line
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return blob


## Sun shadows by preset, read once at ride start. Only the riders and near-chunk props cast them.
static func _apply_shadows(sun: DirectionalLight3D, preset: Dictionary) -> void:
	sun.shadow_enabled = preset.shadows != ""
	if not sun.shadow_enabled:
		return
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if preset.shadows == "pssm2" \
		else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = preset.shadow_distance
	sun.shadow_blur = 1.5  # soft edges hide the texels of a small atlas
	RenderingServer.directional_shadow_atlas_set_size(preset.shadow_atlas, true)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = load("res://scenes/ride_screen.tscn").instantiate()  # its panels are translucent over the world
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.process_mode = Node.PROCESS_MODE_DISABLED  # no pedal-to-start or input until loaded
	layer.add_child(_hud)
	_hud.camera_pressed.connect(next_view)
	_hud.time_of_day_changed.connect(apply_time_of_day)
	_hud.success.connect(celebrate)


func _build_chunk(c: int) -> Node3D:
	var a := c * CHUNK_SAMPLES
	var b := mini(a + CHUNK_SAMPLES, route.pos.size() - 1)
	var chunk := Node3D.new()
	add_child(chunk)
	# Columns across the road, left to right: [offset from centre, height above road].
	var road := SurfaceTool.new()
	var ground := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grid(road, a, b, [[-ROAD_HALF_WIDTH, 0.05], [0.0, 0.05], [ROAD_HALF_WIDTH, 0.05]])
	var right := Terrain.COLUMNS.map(func(offset): return [offset])
	var left := right.map(func(column): return [-column[0]])
	left.reverse()
	var base := _grid(ground, a, b, left, 0, _ground_color)
	_grid(ground, a, b, right, base, _ground_color)
	chunk.add_child(_mesh_instance(road, _road))
	chunk.add_child(_mesh_instance(ground, _terrain))
	var kerbs := SurfaceTool.new()  # raised kerbs and sidewalks through villages
	kerbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walk: float = Scenery.SIDEWALK[1]
	var top: float = 0.05 + Scenery.KERB
	var kerb_base := 0
	for v in _villages:
		var s := maxi(a, v.start)
		var e := mini(b, v.end)
		if s < e:
			# Gutter from the road edge, the kerb face (leaning 2 cm so its two edges colour apart), stone, paving.
			var face := ROAD_HALF_WIDTH + Scenery.GUTTER
			var street := [[ROAD_HALF_WIDTH, 0.05], [face - 0.02, 0.04], [face, top], [Scenery.SIDEWALK[0], top],
				[walk, top], [walk, -0.8]]
			var mirrored := street.map(func(c): return [-c[0], c[1]])
			mirrored.reverse()
			kerb_base = _grid(kerbs, s, e, mirrored, kerb_base, _kerb_color)
			kerb_base = _grid(kerbs, s, e, street, kerb_base, _kerb_color)
	if kerb_base > 0:
		chunk.add_child(_mesh_instance(kerbs, _kerb))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([route.name, c])  # the same scenery every time this chunk is built
	# A transition chunk fades this area's scenery out and the next one's in, by how far along the chunk each item is.
	var mix := Areas.blend(_areas, a)
	_place_area(chunk, mix.a, a, b, rng, func(i: float) -> bool: return mix.a == mix.b or rng.randf() >= (i - a) / (b - a))
	if mix.b != mix.a:
		_place_area(chunk, mix.b, a, b, rng, func(i: float) -> bool: return rng.randf() < (i - a) / (b - a))
	_add_multimesh(chunk, "km_marker", Scenery.km_markers(route, a, b))
	var grass: Array[Transform3D] = []  # dense on the verge; the grass material shrinks it away with distance
	for k in roundi(Graphics.current().grass * Scenery.GRASS_PER_RADIUS):
		var i := rng.randf_range(a, b - 0.001)  # anywhere along the chunk, not just on the 10 m samples
		var offset := rng.randf_range(Scenery.GRASS_BAND[0], Scenery.GRASS_BAND[1]) * (-1.0 if rng.randf() < 0.5 else 1.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
		if not _in_village[int(i)]:
			grass.append(Transform3D(basis, _spot([i, offset])))
	_add_multimesh(chunk, "grass_tuft", grass)
	_place_villages(chunk, a, b)
	return chunk


## Village street tones by distance from the road centre: a darker gutter, a pale kerb stone, grey paving.
func _kerb_color(_i: int, offset: float) -> Color:
	var x := absf(offset)
	if x < ROAD_HALF_WIDTH + Scenery.GUTTER - 0.01:
		return Color(0.42, 0.42, 0.42)
	return Color(0.86, 0.85, 0.82) if x < Scenery.SIDEWALK[0] + 0.01 else Color(0.66, 0.65, 0.62)


## The houses, church and street furniture of any village crossing in samples a..b, fronts to the road.
func _place_villages(chunk: Node3D, a: int, b: int) -> void:
	var kinds := {}  # kind -> transforms
	for v in _villages:
		if v.end < a or v.start >= b:
			continue
		for item in Scenery.village_layout(route, v):
			var i: float = item[1]
			var offset: float = item[2]
			if i < a or i >= b:
				continue
			var basis := _along_road(int(i))  # the model's front (+Z) to the rider's right
			if offset > 0.0:
				basis = basis * Basis(Vector3.UP, PI)
			var at := Scenery.point_at(route, i, offset)
			at.y += 0.05 + Scenery.KERB if absf(offset) <= Scenery.SIDEWALK[1] else _ground_height(int(i), offset)
			if not kinds.has(item[0]):
				var list: Array[Transform3D] = []
				kinds[item[0]] = list
			kinds[item[0]].append(Transform3D(basis, at))
	for kind in kinds:
		_add_multimesh(chunk, kind, kinds[kind])


## Whether a prop at this sample and offset would stand in a village street, which keeps its own furniture.
func _crowds_village(i: float, offset: float) -> bool:
	return _in_village[int(i)] == 1 and absf(offset) < Scenery.VILLAGE_CLEAR


## Near chunks draw every kind in full with shadows. Far ones draw "_far" models, peaks and vine rows, without
## shadows, and hide the rest; turning near swaps the meshes back, with the same transforms and no rebuild.
func _set_detail(chunk: Node3D, near: bool) -> void:
	for instance in chunk.get_children():
		if instance is MultiMeshInstance3D:
			var kind: String = instance.get_meta("kind")
			var far: Mesh = _far_meshes.get(kind)
			instance.multimesh.mesh = _meshes[kind] if near or far == null else far
			instance.visible = near or far != null or kind in Scenery.FAR_AS_IS
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near and kind != "grass_tuft" \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Scatters an area's props, tree lines and vine rows over samples a..b, keeping each one where keep(sample) is true.
func _place_area(chunk: Node3D, area_name: String, a: int, b: int, rng: RandomNumberGenerator, keep: Callable) -> void:
	var area: Dictionary = Areas.DEFS[area_name]
	for name in area.props:
		var spec: Array = area.props[name]
		var transforms: Array[Transform3D] = []
		for k in GraphicsService.prop_count(name, Graphics.settings.preset, area_name):
			var i := rng.randi_range(a, b - 1)
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var offset := rng.randf_range(spec[1], spec[2])
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3))
			if name in Scenery.ALONG_ROAD:
				basis = _along_road(i)
			elif name in Scenery.BUILDINGS:
				basis = basis.orthonormalized()
			if keep.call(i) and not _crowds_village(i, offset):
				transforms.append(Transform3D(basis, _point(i, side * offset) + Vector3.UP * _ground_height(i, side * offset)))
		_add_multimesh(chunk, name, transforms)
	if area.has("lines"):
		var name: String = area.lines[rng.randi() % area.lines.size()]
		var transforms: Array[Transform3D] = []
		for spot in Scenery.line_spots(route, a, b, rng, Graphics.current().scenery):
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.1))
			if keep.call(spot[0]) and not _crowds_village(spot[0], spot[1]):
				transforms.append(Transform3D(basis, _spot(spot)))
		_add_multimesh(chunk, name, transforms)
	if area.has("rows"):
		var transforms: Array[Transform3D] = []
		for spot in Scenery.row_spots(route, a, b, Scenery.row_offsets(Graphics.settings.preset)):
			if keep.call(spot[0]) and not _crowds_village(spot[0], spot[1]):
				transforms.append(Transform3D(_along_road(int(spot[0])), _spot(spot)))
		_add_multimesh(chunk, area.rows, transforms)
	if area.has("peaks"):
		var transforms: Array[Transform3D] = []
		var count := rng.randi_range(area.peaks[0], area.peaks[1])
		for peak in Scenery.peaks(route, a, b, rng, count, Graphics.current().far):
			if keep.call(peak[0]) and Terrain.cover(route, int(peak[0])) < 0.5:  # real mountains replace them
				transforms.append(peak[1])
		_add_multimesh(chunk, "peak", transforms)


## One MultiMesh of a kind of model at the transforms, if there are any; _set_detail picks its near or far mesh.
func _add_multimesh(chunk: Node3D, kind: String, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _meshes[kind]
	multimesh.instance_count = transforms.size()
	for k in transforms.size():
		multimesh.set_instance_transform(k, transforms[k])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.set_meta("kind", kind)
	if kind == "grass_tuft":
		instance.material_override = Scenery.material("grass")
	chunk.add_child(instance)


## Turns a model that runs along X to follow the road at sample i.
func _along_road(i: int) -> Basis:
	return Basis.looking_at(route.pos[i + 1] - route.pos[i]) * Basis(Vector3.UP, PI / 2)


## A [fractional sample, offset] spot from Scenery's placers, on the ground.
func _spot(spot: Array) -> Vector3:
	return Scenery.point_at(route, spot[0], spot[1]) + Vector3.UP * _ground_height(int(spot[0]), spot[1])


## Height of the ground relative to the road at an offset from the centre, between the grid's columns as the mesh is.
func _ground_height(i: int, offset: float) -> float:
	var columns := Terrain.COLUMNS
	var k := clampi(columns.bsearch(absf(offset)), 1, columns.size() - 1)
	var t := clampf(inverse_lerp(columns[k - 1], columns[k], absf(offset)), 0.0, 1.0)
	var side := signf(offset) if offset != 0.0 else 1.0
	return lerpf(Terrain.height(route, _areas, i, side * columns[k - 1]), Terrain.height(route, _areas, i, side * columns[k]), t)


## The ground's vertex colour: the area's tint, with fields bands beyond BAND_START; alpha is the gravel shoulder.
func _ground_color(i: int, offset: float) -> Color:
	var tint := Areas.ground(_areas, route.name, i, signf(offset), absf(offset) >= Areas.BAND_START)
	tint.a = 1.0 - smoothstep(Terrain.SHOULDER, Terrain.HILLS, absf(offset))
	return tint


func _point(i: int, offset: float) -> Vector3:
	return Scenery.point(route, i, offset)


## Adds quads over samples a..b for [offset, height] columns given left to right, sharing vertices so normals are smooth.
## Ground columns give only [offset] and follow the ground height. colors, if given, is (sample, offset) -> vertex colour.
## Vertex indices start at base; returns the base for the next grid in the same SurfaceTool.
func _grid(st: SurfaceTool, a: int, b: int, columns: Array, base := 0, colors := Callable()) -> int:
	var n := columns.size()
	var points: Array[Vector3] = []
	for i in range(a, b + 1):
		for column in columns:
			points.append(_vertex(i, column))
	var width: float = columns[-1][0] - columns[0][0]
	for p in points.size():
		var i := a + p / n
		var u: float = (columns[p % n][0] - columns[0][0]) / width
		st.set_uv(Vector2(u, i * route.step / width))  # square texels, continuous from chunk to chunk
		# How far out, for the terrain's edge fade; none where the far ground (real terrain) carries on past the edge.
		st.set_uv2(Vector2(absf(columns[p % n][0]) / Terrain.COLUMNS[-1] * (1.0 - Terrain.cover(route, i)), 0.0))
		if colors.is_valid():
			st.set_color(colors.call(i, columns[p % n][0]))
		st.add_vertex(points[p])
	for r in b - a:
		for k in n - 1:
			var a0 := r * n + k
			var a1 := a0 + n
			# A sharp corner can make the quad concave; split it along the diagonal that keeps both halves facing up.
			var quad := [a0, a1, a0 + 1, a0 + 1, a1, a1 + 1]
			if Scenery.diagonal(points[a0], points[a0 + 1], points[a1], points[a1 + 1]) == 1:
				quad = [a0, a1, a1 + 1, a0, a1 + 1, a0 + 1]
			for v in quad:
				st.add_index(base + v)
	return base + points.size()


## A column's vertex at sample i: the road and its edge follow the clamped edge, ground columns the ground height.
func _vertex(i: int, column: Array) -> Vector3:
	var offset: float = column[0]
	var height: float = column[1] if column.size() > 1 else Terrain.height(route, _areas, i, offset)
	var at := Scenery.edge(route, i, offset) if absf(offset) <= ROAD_HALF_WIDTH else _point(i, offset)
	return at + Vector3.UP * height


func _mesh_instance(st: SurfaceTool, material: Material) -> MeshInstance3D:
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # road, ground and kerbs only receive
	return instance

