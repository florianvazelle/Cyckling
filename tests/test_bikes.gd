extends RefCounted
## Bundled bikes: complete CC0 / CC-BY records, markers and separate wheels, a size budget, and the rider fitted.

const MAX_TRIANGLES := 20000


static func triangles(node: Node) -> int:
	var count := 0
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for s in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(s)
			var indices = arrays[Mesh.ARRAY_INDEX]
			count += (indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return count


func test_every_bundled_bike_is_complete(t) -> void:
	for id in BikeCatalog.folders():
		var record := BikeCatalog.read(id)
		var errors := BikeCatalog.errors(record)
		t.check(errors.is_empty(), "assets/bikes/%s: %s" % [id, ", ".join(errors)])
		if errors.is_empty():
			var bike := BikeCatalog.load_bike(id)
			t.check(BikeCatalog.node_errors(bike).is_empty(), "%s: %s" % [id, ", ".join(BikeCatalog.node_errors(bike))])
			t.check(triangles(bike) <= MAX_TRIANGLES, "%s has %d triangles" % [id, triangles(bike)])
			bike.free()


func test_records_are_checked(t) -> void:
	var good := {"id": "x", "brand": "B", "model": "M", "author": "A", "source": "https://example.org", "title": "T",
		"licence": "CC-BY-4.0"}
	t.check(BikeCatalog.errors(good) == ["x: no bike.glb"], "only the model is missing")
	var other := good.duplicate()
	other.licence = "CC-BY-NC-4.0"
	t.check(BikeCatalog.errors(other).any(func(e): return e.contains("licence")), "a non-commercial licence is refused")
	var missing := good.duplicate()
	missing.erase("licence")
	t.check(BikeCatalog.errors(missing).any(func(e): return e.contains("no licence")), "a missing licence names the field")


func test_bike_weight(t) -> void:
	t.check(BikeCatalog.weight(BikeCatalog.GENERIC) == 9.0, "the generic bike weighs 9 kg")
	t.check(BikeCatalog.weight_of({"weight_kg": 7.2}) == 7.2, "a valid weight is used")
	t.check(BikeCatalog.weight_of({}) == 9.0, "missing weight: 9 kg")
	t.check(BikeCatalog.weight_of({"weight_kg": 45}) == 9.0 and BikeCatalog.weight_of({"weight_kg": "8"}) == 9.0, "out of range or not a number: 9 kg")


func test_generic_bike(t) -> void:
	t.check(BikeCatalog.list()[0].id == BikeCatalog.GENERIC, "the generic bike comes first")
	var bike := BikeCatalog.load_bike(BikeCatalog.GENERIC)
	t.check(BikeCatalog.node_errors(bike).is_empty(), "markers and wheels: %s" % ", ".join(BikeCatalog.node_errors(bike)))
	var budget: int = load("res://tests/test_models.gd").RIDER_BUDGETS[BikeCatalog.GENERIC_PATH]
	t.check(triangles(bike) <= budget, "the generic bike has %d triangles, budget %d" % [triangles(bike), budget])
	for name in ["WheelFront", "WheelRear"]:
		var wheel: MeshInstance3D = bike.get_node(name)
		var bottom := wheel.position.y + wheel.get_aabb().position.y
		t.check(absf(bottom) < 0.02, "%s touches the road, bottom at %.3f m" % [name, bottom])
	bike.free()
	t.check(BikeCatalog.load_bike("no-such-bike").get_node_or_null("WheelFront") != null, "an unknown bike gives the generic one")


func test_rider_sits_on_the_bike(t) -> void:
	var rig := RiderRig.new()
	t.check(rig.rider.position.is_zero_approx() and rig.rider.scale.is_equal_approx(Vector3.ONE),
		"the clips were made on the generic bike, so the rider needs no fitting")
	rig.free()
