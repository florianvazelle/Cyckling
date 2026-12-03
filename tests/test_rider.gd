extends RefCounted
## The animated rider, the ride feedback effects and the saved look.

const LOOK_DIR := "user://test/look"


func test_skeleton_has_the_bones_the_rig_uses(t) -> void:
	var rig := RiderRig.new()
	for bone in ["head", "foot_l", "foot_r"] + RiderRig.CHEER_BONES:
		t.check(rig.skeleton.find_bone(bone) >= 0, "rider.glb has no %s bone" % bone)
	var player: AnimationPlayer = rig.rider.get_node("AnimationPlayer")
	for clip in ["pedal", "pedal_standing", "coast", "foot_down", "arm_up"]:
		t.check(player.has_animation(clip), "rider.glb has no %s clip" % clip)
	t.check(is_equal_approx(player.get_animation("pedal").length, 1.0), "the pedal clip is one crank turn of 1 s")
	rig.free()


func test_cadence_turns_crank_and_legs_together(t) -> void:
	t.check(is_equal_approx(RiderRig.crank_turns_per_second(90.0), 1.5), "90 rpm is 1.5 turns a second")
	var rig := RiderRig.new()
	for i in 10:
		rig.update(0.1, 90.0, 8.0, 200.0, 200.0, 0.0, false)
	t.check(is_equal_approx(rig.phase, 1.5), "1.5 turns after 1 s at 90 rpm, got %.3f" % rig.phase)
	t.check(is_equal_approx(rig.bike.get_node("Crank").rotation.x, PI), "the crank is half a turn on")
	t.check(rig.state == "ride", "pedalling")
	var wheel: float = rig.bike.get_node("WheelRear").rotation.x
	for i in 10:
		rig.update(0.1, 0.0, 8.0, 0.0, 200.0, 0.0, false)
	t.check(is_equal_approx(rig.phase, 2.0) and rig.state == "coast", "coasting stops with the cranks level")
	t.check(rig.bike.get_node("WheelRear").rotation.x != wheel, "the wheels keep turning while coasting")
	rig.update(0.1, 0.0, 0.0, 0.0, 200.0, 0.0, true)
	t.check(rig.state == "foot_down", "paused: a foot down")
	rig.free()


func test_no_cadence_follows_speed(t) -> void:
	t.check(RiderRig.estimated_cadence(0.0) == 0.0, "stopped")
	t.check(is_equal_approx(RiderRig.estimated_cadence(40.0 / 3.6), 90.0), "90 rpm at speed")
	var rig := RiderRig.new()
	rig.update(1.0, null, 10.0, 200.0, 200.0, 0.0, false)
	t.check(is_equal_approx(rig.phase, 1.5), "estimated 90 rpm without a cadence sensor")
	rig.free()


func test_wheels_at_36_kmh(t) -> void:
	var turns := RiderRig.wheel_turns_per_second(10.0)
	t.check(absf(turns - 4.8) < 0.1, "about 4.8 turns a second at 36 km/h, got %.2f" % turns)


func test_standing_rule(t) -> void:
	var rig := RiderRig.new()
	var seconds := 0.0
	while seconds < 3.0:
		rig.update_posture(1.3, 0.0, 90.0, 0.1)
		seconds += 0.1
		if seconds < 1.95:
			t.check(not rig.standing, "seated before 2 s at 130 %")
	t.check(rig.standing, "out of the saddle after 3 s at 130 %")
	for i in 19:
		rig.update_posture(1.0, 0.0, 90.0, 0.1)
	t.check(rig.standing, "still standing 1.9 s after the effort")
	rig.update_posture(1.0, 0.0, 90.0, 0.2)
	t.check(not rig.standing, "seated 2 s after the effort")
	rig.update_posture(0.8, 9.0, 60.0, 0.1)
	t.check(rig.standing, "a steep grade at low cadence stands at once")
	rig.free()


func test_feel_effects(t) -> void:
	t.check(RideFeel.fov_kick(60.0) == 8.0 and RideFeel.fov_kick(90.0) == 8.0, "8 degrees at 60 km/h and above")
	t.check(RideFeel.fov_kick(30.0) > 0.0 and RideFeel.fov_kick(30.0) < 8.0, "a partial kick at 30 km/h")
	t.check(RideFeel.shake_amount(1.4) == 0.0 and RideFeel.shake_amount(1.8) > 0.0, "shake above 150 % FTP only")
	t.check(RideFeel.shake_amount(5.0) <= 1.0, "never more than 1 degree")
	t.check(RideFeel.particles(RideFeel.CONFETTI, true) == RideFeel.CONFETTI / 4, "Low graphics: a quarter")
	var feel := RideFeel.new()
	feel.update(0.1, 60.0 / 3.6, 1.8)
	t.check(feel.kick > 0.0 and feel.shake > 0.0, "kick and shake on a hard descent")
	feel.update(0.5, 60.0 / 3.6, 1.0)
	t.check(feel.shake == 0.0, "the shake stops within half a second")
	t.check(feel.celebrate(Vector3.ZERO), "confetti")
	feel.update(5.0, 0.0, 0.0)
	t.check(not feel.celebrate(Vector3.ZERO), "no confetti again within 10 s")
	feel.update(5.1, 0.0, 0.0)
	t.check(feel.celebrate(Vector3.ZERO), "confetti again after 10 s")
	feel.free()


func test_reduce_motion(t) -> void:
	var feel := RideFeel.new()
	feel.reduce_motion = true
	for i in 20:
		feel.update(0.1, 60.0 / 3.6, 1.8)
	t.check(feel.kick == 0.0 and feel.shake == 0.0, "no field of view change and no shake")
	t.check(not feel.celebrate(Vector3.ZERO), "no confetti")
	feel.free()
	var profile := RiderProfile.new()
	t.check(profile.data.reduce_motion == false, "off by default")
	t.check(profile.set_value("reduce_motion", true, false) == "" and profile.data.reduce_motion, "can be turned on")
	t.check(profile.set_value("reduce_motion", "yes", false) != "", "only on or off")
	profile.free()


func test_look_falls_back_per_field(t) -> void:
	t.clean(LOOK_DIR)
	var saved := RiderLook.path
	RiderLook.path = LOOK_DIR + "/look.json"
	t.check(RiderLook.load_look() == RiderLook.defaults(), "defaults without a saved look")
	t.check(RiderLook.load_look().bike == BikeCatalog.GENERIC, "a new rider rides the generic bike")
	JsonFile.write(RiderLook.path, {"bike": "removed-bike", "jersey": "red", "head": "cap", "glasses": "gone"})
	var look := RiderLook.load_look()
	t.check(look.bike == BikeCatalog.GENERIC, "a removed bike falls back to the generic bike")
	t.check(look.jersey == "red" and look.head == "cap", "the other choices are kept")
	t.check(look.glasses == RiderLook.defaults().glasses, "an unknown item falls back to its default")
	look.pattern = "hoops"
	RiderLook.save(look)
	t.check(RiderLook.load_look() == look, "the look survives a restart")
	RiderLook.path = saved


func test_items_follow_head_and_feet(t) -> void:
	var rig := RiderRig.new()
	var look := RiderLook.defaults()
	look.head = "cap"
	look.glasses = "sport"
	RiderLook.apply(look, rig)
	for slot in ["head", "glasses", "shoes"]:
		t.check(not rig.worn(slot).is_empty(), "%s worn" % slot)
		for attachment: BoneAttachment3D in rig.worn(slot):
			t.check(attachment.get_parent() == rig.skeleton and attachment.bone_name in ["head", "foot_l", "foot_r"],
				"%s rides on a head or foot bone, got %s" % [slot, attachment.bone_name])
			# Where the item sits, in skeleton space, with the bone turned: it must stay on the bone.
			var bone := rig.skeleton.find_bone(attachment.bone_name)
			var item: MeshInstance3D = attachment.find_children("*", "MeshInstance3D", true, false)[0]
			var turned := Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0, 0.1, 0)) * rig.skeleton.get_bone_global_rest(bone)
			var on_bone := Transform3D.IDENTITY
			var node: Node3D = item
			while node != attachment:
				on_bone = node.transform * on_bone
				node = node.get_parent()
			var centre := turned * on_bone * item.get_aabb().get_center()
			t.check(centre.distance_to(turned.origin) < 0.2, "%s sits on the %s, %.2f m away" % [slot, attachment.bone_name,
				centre.distance_to(turned.origin)])
	rig.free()


## The material of a rig's surface, with its per-rider override if it has one.
static func surface_material(rig: RiderRig, surface: String) -> BaseMaterial3D:
	for i in rig.body.mesh.get_surface_count():
		if rig.body.mesh.surface_get_material(i).resource_name == surface:
			var m = rig.body.get_surface_override_material(i)
			return m if m else rig.body.mesh.surface_get_material(i)
	return null


func test_recolour_keeps_the_finish(t) -> void:
	var rig := RiderRig.new()
	var rival := RiderRig.new()
	rival.set_color("jersey", Color.BLUE)
	rig.set_color("jersey", Color(0.78, 0.16, 0.16), "hoops")
	var red := surface_material(rig, "jersey")
	t.check(red.albedo_texture and red.albedo_texture.resource_path == RiderRig.DETAIL_PATH, "the jersey keeps its detail texture")
	t.check(red.vertex_color_use_as_albedo, "the jersey keeps its baked AO")
	t.check(red.uv1_offset == Vector3(RiderRig.CELL, 0, 0), "red hoops use the hoops cell, got %s" % red.uv1_offset)
	t.check(surface_material(rival, "jersey").albedo_color == Color.BLUE, "the rival keeps its own jersey colour")
	rig.set_color("jersey", Color(0.11, 0.11, 0.12), "stripe")
	var black := surface_material(rig, "jersey")
	t.check(black.uv1_offset == Vector3(2 * RiderRig.CELL, RiderRig.LIGHT_ROWS * RiderRig.CELL, 0),
		"a black jersey takes the light stripe cell, got %s" % black.uv1_offset)
	t.check(is_equal_approx(black.albedo_color.r * RiderRig.PATTERN_BASE, 0.11), "and its tint makes up for the darker base")
	rig.set_color("jersey", Color(0.11, 0.11, 0.12))
	t.check(surface_material(rig, "jersey").uv1_offset == Vector3.ZERO, "plain goes back to the plain cell")
	for part in [rig.bike.get_node("Frame"), rig.worn("shoes")[0].get_child(0)]:
		var m := (part as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
		t.check(m.albedo_texture != null and m.vertex_color_use_as_albedo, "%s is dressed with the detail texture" % part.name)
	rig.free()
	rival.free()
