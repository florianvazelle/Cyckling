class_name RiderRig
extends Node3D
## The rider on a bike, facing +Z: rider.glb (mesh2motion skeleton, cycling clips) fitted to a bike's markers.
## One crank phase (in turns) drives both the bike's Crank node and the pedal clips, so feet never leave the pedals.
## Items (helmet, cap, glasses, shoe soles) ride on BoneAttachment3D nodes, so they follow the head and feet.
## Every part's materials get the grey rider_detail.png and the AO baked in its vertex colours; colours are tints.

const RIDER_PATH := "res://assets/models/rider.glb"
const WHEEL_RADIUS := 0.335  # 700x25c: 2.1 m round, so 36 km/h is about 4.8 turns a second
const ESTIMATE_CADENCE := 90.0
const STAND_POWER := 1.2  # of FTP
const STAND_GRADE := 8.0  # %
const STAND_CADENCE := 70.0
const POSTURE_HOLD := 2.0  # s
const STAND_EASE := 0.4  # s
## Bones the arm_up one-shot moves: the raised arm only, so the torso, the other hand on the bars and the legs keep
## the posture under it (arm_up's seated torso lifted the right hand 11 cm off the bars when out of the saddle).
const CHEER_BONES := ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l"]
const SURFACES := ["jersey", "shorts", "shoes", "skin"]
const DETAIL_PATH := "res://assets/textures/rider_detail.png"
## Jersey pattern cells, in cells right of the plain one in rider_detail.png (tools/make_textures.py RIDER_CELLS).
const PATTERN_COLUMNS := {"plain": 0, "hoops": 1, "stripe": 2}
const CELL := 0.25  # one cell of the 4 x 4 grid, in UV
const LIGHT_ROWS := 3  # the light-band pattern cells, for dark colours, sit this many cells down
const PATTERN_BASE := 0.55  # the light-band cells' base grey, which the tint makes up for

var bike_id := ""
var bike: Node3D
var rider: Node3D
var skeleton: Skeleton3D
var tree: AnimationTree
var body: MeshInstance3D
var phase := 0.0  # crank turns; the clip time of the pedal clips
var standing := false
var state := "ride"  # ride, coast or foot_down
var _hard_for := 0.0
var _easy_for := 0.0
var _stand := 0.0
var _worn := {}  # slot -> attached nodes
static var _generic_fit := []  # [saddle, crank] of the generic bike, which the clips were made on


func _init(id := BikeCatalog.GENERIC) -> void:
	rider = load(RIDER_PATH).instantiate()
	add_child(rider)
	skeleton = rider.find_children("*", "Skeleton3D")[0]
	body = skeleton.find_children("*", "MeshInstance3D")[0]
	dress(rider)
	_build_tree()
	set_bike(id)
	wear("shoes", "shoes")


## Swaps the bike and refits the rider: crank on crank, scaled by the saddle-to-crank distance.
func set_bike(id: String) -> void:
	if id == bike_id and bike:
		return
	if bike:
		bike.free()
	bike = BikeCatalog.load_bike(id)
	bike_id = id if BikeCatalog.has(id) else BikeCatalog.GENERIC
	add_child(bike)
	dress(bike)
	if _generic_fit.is_empty():
		var generic := BikeCatalog.load_bike(BikeCatalog.GENERIC)
		_generic_fit = [generic.get_node("Saddle").position, generic.get_node("Crank").position]
		generic.free()
	var saddle: Vector3 = bike.get_node("Saddle").position
	var crank: Vector3 = bike.get_node("Crank").position
	var k := saddle.distance_to(crank) / (_generic_fit[0] as Vector3).distance_to(_generic_fit[1])
	rider.scale = Vector3.ONE * k
	rider.position = crank - _generic_fit[1] * k


## Colours a named surface of the rider (jersey, shorts, shoes, skin) or of the bike (frame), keeping its texture.
## A pattern (hoops, stripe) moves the surface's UVs to that pattern's cell; dark colours take the light-band cells.
func set_color(surface: String, color: Color, pattern := "plain") -> void:
	var mesh := body if surface in SURFACES else bike.get_node_or_null("Frame") as MeshInstance3D
	if mesh == null:
		return
	var light := pattern_column(pattern) > 0 and color.v < 0.5
	for i in mesh.mesh.get_surface_count():
		var base := mesh.mesh.surface_get_material(i)
		if base and base.resource_name == surface:
			var m := (base as BaseMaterial3D).duplicate() as BaseMaterial3D
			var k := 1.0 / PATTERN_BASE if light else 1.0
			m.albedo_color = Color(color.r * k, color.g * k, color.b * k, color.a)
			m.uv1_offset = Vector3(pattern_column(pattern) * CELL, LIGHT_ROWS * CELL if light else 0.0, 0.0)
			mesh.set_surface_override_material(i, m)


static func pattern_column(pattern: String) -> int:
	return PATTERN_COLUMNS.get(pattern, 0)


## Puts the detail texture and the baked AO on every material under node (imported materials are shared, so each
## is set once for every rider).
static func dress(node: Node) -> void:
	var detail: Texture2D = load(DETAIL_PATH)
	var meshes := node.find_children("*", "MeshInstance3D")
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		for i in mesh.mesh.get_surface_count():
			var m := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if m and m.albedo_texture != detail:
				m.albedo_texture = detail
				m.vertex_color_use_as_albedo = true
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Puts an item GLB from assets/rider/ on its bone ("" takes it off). Shoes put Left and Right on the feet.
func wear(slot: String, model: String) -> void:
	for node in _worn.get(slot, []):
		node.queue_free()
	_worn[slot] = []
	if model == "":
		return
	var item: Node3D = load("res://assets/rider/%s.glb" % model).instantiate()
	dress(item)
	var parts := {"head": item} if slot != "shoes" else {"foot_l": item.get_node("Left"), "foot_r": item.get_node("Right")}
	for bone in parts:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = bone
		skeleton.add_child(attachment)
		var part: Node3D = parts[bone]
		if part != item:
			part.owner = null
			part.get_parent().remove_child(part)
		attachment.add_child(part)
		# Items are modelled where they sit on the body at rest: undo the bone's rest pose.
		part.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
		_worn[slot].append(attachment)
	if slot == "shoes":
		item.free()


func worn(slot: String) -> Array:
	return _worn.get(slot, [])


## Moves legs, crank and wheels for one frame. cadence null: estimated from speed.
func update(delta: float, cadence: Variant, speed: float, power: Variant, ftp: float, grade: float, paused: bool) -> void:
	var rpm: float = cadence if cadence != null else estimated_cadence(speed)
	var watts: float = power if power != null else 0.0
	update_posture(watts / maxf(ftp, 1.0), grade, rpm, delta)
	_stand = move_toward(_stand, 1.0 if standing and not paused else 0.0, delta / STAND_EASE)
	if rpm > 0.0 and not paused:
		phase += crank_turns_per_second(rpm) * delta
		state = "ride"
	else:  # finish the turn to cranks level, then hold the coast or foot-down pose
		var level := ceilf(phase - 0.0001)
		phase = move_toward(phase, level, delta)
		if is_equal_approx(phase, level):
			state = "foot_down" if paused else "coast"
	bike.get_node("Crank").rotation.x = fposmod(phase, 1.0) * TAU
	var spin := wheel_turns_per_second(speed) * TAU * delta
	bike.get_node("WheelFront").rotation.x += spin
	bike.get_node("WheelRear").rotation.x += spin
	tree.set("parameters/stand/blend_amount", _stand)
	tree.set("parameters/seek/seek_request", fposmod(phase, 1.0))
	tree.set("parameters/state/transition_request", state)


## Raises an arm for about 2 seconds; the legs keep pedalling.
func celebrate() -> void:
	tree.set("parameters/cheer/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Out of the saddle after 2 s above 120 % FTP, or at once on a grade over 8 % under 70 rpm; back down once neither
## has held for 2 s.
func update_posture(power_ratio: float, grade: float, cadence: float, delta: float) -> bool:
	var hard := power_ratio > STAND_POWER
	var steep := grade > STAND_GRADE and cadence < STAND_CADENCE and cadence > 0.0
	_hard_for = _hard_for + delta if hard else 0.0
	_easy_for = 0.0 if hard or steep else _easy_for + delta
	if _hard_for >= POSTURE_HOLD or steep:
		standing = true
	elif _easy_for >= POSTURE_HOLD:
		standing = false
	return standing


static func crank_turns_per_second(cadence: float) -> float:
	return cadence / 60.0


static func wheel_turns_per_second(speed_mps: float, radius := WHEEL_RADIUS) -> float:
	return speed_mps / (TAU * radius)


## 90 rpm at 30 km/h and above, less below, 0 when stopped.
static func estimated_cadence(speed_mps: float) -> float:
	return 0.0 if speed_mps < 0.5 else minf(ESTIMATE_CADENCE, speed_mps * 3.6 / 30.0 * ESTIMATE_CADENCE)


func _build_tree() -> void:
	var player: AnimationPlayer = rider.get_node("AnimationPlayer")
	var bt := AnimationNodeBlendTree.new()
	var clips := {}
	for clip in ["pedal", "pedal_standing", "coast", "foot_down", "arm_up"]:
		clips[clip] = AnimationNodeAnimation.new()
		clips[clip].animation = clip
		bt.add_node(clip, clips[clip])
	bt.add_node("stand", AnimationNodeBlend2.new())
	bt.add_node("seek", AnimationNodeTimeSeek.new())
	var transition := AnimationNodeTransition.new()
	for input in ["ride", "coast", "foot_down"]:
		transition.add_input(input)
	transition.xfade_time = 0.3
	bt.add_node("state", transition)
	var cheer := AnimationNodeOneShot.new()
	cheer.filter_enabled = true
	cheer.fadein_time = 0.2
	cheer.fadeout_time = 0.3
	var skeleton_path := str(rider.get_path_to(skeleton))
	for bone in CHEER_BONES:
		cheer.set_filter_path(NodePath("%s:%s" % [skeleton_path, bone]), true)
	bt.add_node("cheer", cheer)
	bt.connect_node("stand", 0, "pedal")
	bt.connect_node("stand", 1, "pedal_standing")
	bt.connect_node("seek", 0, "stand")
	bt.connect_node("state", 0, "seek")
	bt.connect_node("state", 1, "coast")
	bt.connect_node("state", 2, "foot_down")
	bt.connect_node("cheer", 0, "state")
	bt.connect_node("cheer", 1, "arm_up")
	bt.connect_node("output", 0, "cheer")
	tree = AnimationTree.new()
	rider.add_child(tree)
	tree.root_node = NodePath("..")
	tree.anim_player = tree.get_path_to(player)
	tree.tree_root = bt
	tree.active = true
