class_name RideFeel
extends Node3D
## Ride feedback in one place: field of view kick with speed, wind streaks above 40 km/h, camera shake above 150 % FTP
## and confetti on success moments (at most once per 10 s). Reduce motion turns the kick, shake and confetti off;
## Low graphics uses a quarter of the particles. CPU particles, so the web's compatibility renderer shows them too.

const FOV_KICK := 8.0  # degrees at 60 km/h and above
const FOV_FROM_KMH := 20.0
const FOV_FULL_KMH := 60.0
const STREAK_KMH := 40.0
const SHAKE_FROM := 1.5  # of FTP
const MAX_SHAKE := 1.0  # degrees
const SHAKE_FADE := 0.5  # s to stop once power drops
const CONFETTI_COOLDOWN := 10.0
const CONFETTI := 160
const STREAKS := 48

var camera: Camera3D
var base_fov := 75.0
var reduce_motion := false
var low := false
var kick := 0.0  # current field of view kick, degrees
var shake := 0.0  # current shake amplitude, degrees
var streaks: CPUParticles3D
var confetti: CPUParticles3D
var _time := 0.0
var _last_confetti := -INF


func setup(cam: Camera3D, low_graphics: bool) -> void:
	camera = cam
	base_fov = cam.fov
	low = low_graphics
	streaks = _streaks()
	camera.add_child(streaks)
	confetti = _confetti()
	add_child(confetti)


## Field of view kick for a speed: 0 up to 20 km/h, rising to 8 degrees at 60 km/h.
static func fov_kick(kmh: float) -> float:
	return FOV_KICK * clampf((kmh - FOV_FROM_KMH) / (FOV_FULL_KMH - FOV_FROM_KMH), 0.0, 1.0)


## Shake amplitude in degrees for power / FTP: 0 up to 150 %, 0.4 there, 1 at 200 % and above.
static func shake_amount(power_ratio: float) -> float:
	return 0.0 if power_ratio <= SHAKE_FROM else minf(MAX_SHAKE, 0.4 + (power_ratio - SHAKE_FROM) * 1.2)


static func particles(full: int, low_graphics: bool) -> int:
	return full / 4 if low_graphics else full


## Call after the camera has been aimed for this frame.
func update(delta: float, speed_mps: float, power_ratio: float) -> void:
	_time += delta
	var kmh := speed_mps * 3.6
	kick = lerpf(kick, 0.0 if reduce_motion else fov_kick(kmh), 1.0 - exp(-2.0 * delta))
	var target := 0.0 if reduce_motion else shake_amount(power_ratio)
	shake = target if target > shake else move_toward(shake, target, delta * MAX_SHAKE / SHAKE_FADE)
	if camera:
		camera.fov = base_fov + kick
		if shake > 0.0:  # two out-of-step waves, so it reads as rough road rather than a wobble
			camera.rotate_object_local(Vector3.RIGHT, deg_to_rad(shake * sin(_time * 37.0)))
			camera.rotate_object_local(Vector3.FORWARD, deg_to_rad(shake * 0.6 * sin(_time * 23.0 + 1.0)))
		streaks.emitting = kmh > STREAK_KMH


## Confetti around `at`; false when it is off or played less than 10 s ago.
func celebrate(at: Vector3) -> bool:
	if reduce_motion or _time - _last_confetti < CONFETTI_COOLDOWN:
		return false
	_last_confetti = _time
	if confetti:
		confetti.global_position = at + Vector3.UP * 2.2
		confetti.restart()
	return true


func _confetti() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = particles(CONFETTI, low)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.lifetime = 2.5
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -5.0, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = [0.0, 0.25, 0.5, 0.75]
	colors.colors = [Color("#f2c230"), Color("#e75a9a"), Color("#2f9bd0"), Color("#5cc46b")]
	p.color_initial_ramp = colors
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.05)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = m
	p.mesh = quad
	return p


func _streaks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = particles(STREAKS, low)
	p.emitting = false
	p.lifetime = 0.35
	p.local_coords = true  # rides with the camera
	p.position = Vector3(0, 0, -6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.0, 1.8, 2.0)
	p.direction = Vector3(0, 0, 1)  # toward the camera, which looks down -Z
	p.spread = 0.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 22.0
	p.initial_velocity_max = 30.0
	p.particle_flag_align_y = true
	var box := BoxMesh.new()
	box.size = Vector3(0.012, 0.7, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.35)
	box.material = m
	p.mesh = box
	return p
