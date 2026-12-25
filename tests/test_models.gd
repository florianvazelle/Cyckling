extends RefCounted

## Most triangles each model may have near, and its far version (trees, bushes and buildings); see the
## world-visual-overhaul design, section 4. Vine rows and peaks are drawn by the hundred or hundreds of metres wide,
## so they stay lean.
const BUDGETS := {"tree_pine": 1800, "tree_round": 1800, "tree_birch": 1800, "plane_tree": 1800, "poplar": 1800,
	"bush": 500, "grass_tuft": 24, "rock": 400, "fence": 500, "stone_wall": 500, "hay_bale": 400, "house": 3500,
	"barn": 3000, "chalet": 3000, "stone_hut": 1500, "km_marker": 300, "vine_row": 300, "peak": 200,
	"farmhouse": 3500, "village_house": 3500, "village_house_2": 3500, "church": 5000, "bush_flowering": 500,
	"lamp_post": 300, "bench": 300, "planter": 300, "signpost": 300, "field_gate": 300, "power_pole": 300,
	"flower_patch": 300, "bollard": 300}
const FAR_BUDGETS := {"tree_pine": 12, "tree_round": 12, "tree_birch": 12, "plane_tree": 12, "poplar": 12, "bush": 8,
	"house": 150, "barn": 150, "chalet": 150, "stone_hut": 150, "farmhouse": 150, "village_house": 150,
	"village_house_2": 150, "church": 200, "bush_flowering": 8}
## A near chunk of any area on High.
const CHUNK_BUDGET := 120000
## The road in a 50-sample chunk: 2 quads across (its shader draws the lines), 2 triangles per quad.
const ROAD_TRIANGLES := 50 * 2 * 2


static func triangles(name: String) -> int:
	var mesh := Scenery.mesh_of(load("res://assets/models/%s.glb" % name))
	var count := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices = arrays[Mesh.ARRAY_INDEX]
		count += (indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return count


static func exists(name: String) -> bool:
	return ResourceLoader.exists("res://assets/models/%s.glb" % name)


func test_models_within_budget(t) -> void:
	for name in BUDGETS:
		if not exists(name):
			t.check(false, "%s.glb is missing" % name)
			continue
		var tris := triangles(name)
		t.check(tris <= BUDGETS[name], "%s has %d triangles, budget %d" % [name, tris, BUDGETS[name]])


func test_far_models_within_budget(t) -> void:
	for name in FAR_BUDGETS:
		if not exists(name + "_far"):
			t.check(false, "%s has no _far model" % name)
			continue
		var tris := triangles(name + "_far")
		t.check(tris <= FAR_BUDGETS[name], "%s_far has %d triangles, budget %d" % [name, tris, FAR_BUDGETS[name]])


## A building's far model stands where its near one does (or it jumps when the chunk turns near), and both reach
## below the ground so a building on a slope never floats.
func test_far_buildings_match_near(t) -> void:
	for name in Scenery.VILLAGE_HOUSES + Scenery.BUILDINGS + ["church"]:
		var near := Scenery.mesh_of(load("res://assets/models/%s.glb" % name)).get_aabb()
		var far := Scenery.mesh_of(load("res://assets/models/%s_far.glb" % name)).get_aabb()
		var centre := (near.get_center() - far.get_center()) * Vector3(1, 0, 1)
		t.check(centre.length() < 0.5, "%s_far is %.2f m off the near model" % [name, centre.length()])
		t.check(near.position.y <= -1.0 and far.position.y <= -1.0, "%s reaches below the ground" % name)


func test_uvs_inside_the_atlas(t) -> void:
	for name in BUDGETS.keys() + FAR_BUDGETS.keys().map(func(n): return n + "_far"):
		if not exists(name):
			continue
		var mesh := Scenery.mesh_of(load("res://assets/models/%s.glb" % name))
		for s in mesh.get_surface_count():
			var uvs = mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
			var outside := 0
			for uv: Vector2 in (uvs if uvs != null else []):
				if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
					outside += 1
			t.check(outside == 0, "%s has %d UVs outside the atlas" % [name, outside])


## The game draws every world model with the shared atlas: an image inside a .glb would only add a copy to the build.
func test_models_carry_no_images(t) -> void:
	for file in DirAccess.get_files_at("res://assets/models"):
		t.check(not file.contains("_atlas.png"), "%s is a copy of the atlas" % file)


func test_every_prop_has_a_budget(t) -> void:
	for name in Areas.prop_names():
		t.check(BUDGETS.has(name), "%s has no triangle budget" % name)


func test_chunk_within_budget(t) -> void:
	if not (exists("km_marker") and Areas.prop_names().all(exists)):
		t.check(false, "chunk total needs every scenery model built")
		return
	for area in Areas.DEFS:
		var props: Dictionary = Areas.DEFS[area].props
		var total := triangles("km_marker") + ROAD_TRIANGLES
		total += roundi(GraphicsService.PRESETS.high.grass * Scenery.GRASS_PER_RADIUS) * triangles("grass_tuft")
		for name in props:
			total += props[name][0] * triangles(name)
		var span := Areas.CHUNK_SAMPLES * Route.STEP
		if Areas.DEFS[area].has("lines"):  # the longest line, on both sides, of the biggest line model
			var biggest: int = Areas.DEFS[area].lines.map(triangles).max()
			total += 2 * (floori(Scenery.LINE_LENGTH[1] / Scenery.LINE_SPACING[0]) + 1) * biggest
		if Areas.DEFS[area].has("rows"):
			total += 2 * Scenery.ROW_OFFSETS.size() * ceili(span / Scenery.ROW_LENGTH) * triangles(Areas.DEFS[area].rows)
		if Areas.DEFS[area].has("peaks"):
			total += Areas.DEFS[area].peaks[1] * triangles("peak")
		t.check(total <= CHUNK_BUDGET, "a %s chunk has %d triangles, budget %d" % [area, total, CHUNK_BUDGET])


func test_scenery_variety(t) -> void:
	for area in Areas.DEFS:
		var props: Dictionary = Areas.DEFS[area].props
		var kinds := props.keys().filter(func(name): return props[name][0] >= 1)
		t.check(kinds.size() + 1 >= 8, "a %s chunk has at least 8 kinds with the km stone, got %d" % [area, kinds.size() + 1])


func test_km_markers(t) -> void:
	var route := RouteLibrary.load_route(RouteLibrary.list()[0].id)
	var markers: Array[Transform3D] = []
	for a in range(0, route.pos.size() - 1, 50):  # the world's 500 m chunks
		markers.append_array(Scenery.km_markers(route, a, mini(a + 50, route.pos.size() - 1)))
	t.check(markers.size() == int(route.distance / 1000.0), "%d markers on %.0f m" % [markers.size(), route.distance])
	for m in markers:
		var nearest := INF
		for p in route.pos:
			nearest = minf(nearest, Vector2(p.x - m.origin.x, p.z - m.origin.z).length())
		t.check(nearest >= 3.0, "marker on the road, %.2f m from the centre" % nearest)
		var i := 0
		for k in route.pos.size():
			if route.pos[k].distance_to(m.origin) < route.pos[i].distance_to(m.origin):
				i = k
		t.check(m.basis.z.dot(route.pos[i] - m.origin) > 0.0, "marker plate faces away from the road")


## A 2 m-radius hairpin (legs 4 m apart) sampled every 10 m, as a tight GPX switchback comes out.
static func hairpin_route() -> Route:
	var route := Route.new()
	var leg := 100.0
	var arc := PI * 2.0
	var s := 0.0
	while s <= 2.0 * leg + arc:
		if s < leg:
			route.pos.append(Vector3(0.0, 0.0, -s))
		elif s < leg + arc:
			var a := (s - leg) / 2.0
			route.pos.append(Vector3(2.0 - 2.0 * cos(a), 0.0, -leg - 2.0 * sin(a)))
		else:
			route.pos.append(Vector3(4.0, 0.0, -leg + (s - leg - arc)))
		s += Route.STEP
	return route


func test_road_edge_never_folds(t) -> void:
	var route := hairpin_route()
	for i in route.pos.size() - 1:
		# Left edge, centre, right edge (3 m half-width) at this sample and the next.
		var now := [Scenery.edge(route, i, -3.0), route.pos[i], Scenery.edge(route, i, 3.0)]
		var next := [Scenery.edge(route, i + 1, -3.0), route.pos[i + 1], Scenery.edge(route, i + 1, 3.0)]
		for k in 2:
			t.check(Scenery.diagonal(now[k], now[k + 1], next[k], next[k + 1]) >= 0, "road folds at sample %d, half %d" % [i, k])
	var folded := Scenery.diagonal(Vector3(-3, 0, 0), Vector3.ZERO, Vector3(0, 0, -10), Vector3(-3, 0, -10))
	t.check(folded == -1, "a quad whose edges swap is folded")
	var gentle := Route.generated(1)
	for i in range(1, 2000):
		var moved := Scenery.edge(gentle, i, 3.0).distance_to(Scenery.point(gentle, i, 3.0))
		t.check(moved < 0.05, "a gentle bend keeps its edge, moved %.3f m at %d" % [moved, i])
	var straight := Route.generated(1)
	for i in [5, 50, 500]:
		var bend := Scenery.edge(straight, i, 3.0).distance_to(Scenery.point(straight, i, 3.0))
		t.check(bend < 0.001, "a gentle bend is not clamped, moved %.3f m" % bend)


func test_scenery_off_the_road(t) -> void:
	for area in Areas.DEFS:
		for name in Areas.DEFS[area].props:
			t.check(Areas.DEFS[area].props[name][1] >= 4.0, "%s %s may stand within 4 m of the centre" % [area, name])
	var route := RouteLibrary.load_route(RouteLibrary.list()[0].id)
	var rng := RandomNumberGenerator.new()
	var spots := Scenery.row_spots(route, 0, 50, Scenery.ROW_OFFSETS)
	for c in 20:
		rng.seed = c
		spots += Scenery.line_spots(route, c * 50, c * 50 + 50, rng, 1.0)
	var near := spots.filter(func(spot):
		var at := Scenery.point_at(route, spot[0], spot[1])
		var centre: Vector3 = route.pos[roundi(spot[0])]
		return Vector2(at.x - centre.x, at.z - centre.z).length() < 4.0)
	t.check(spots.size() > 100 and near.is_empty(), "%d of %d line and row spots within 4 m of the centre" % [near.size(), spots.size()])
	t.check(Scenery.row_offsets("low").size() < Scenery.row_offsets("high").size(), "Low has fewer vine rows")


func test_peaks_within_view(t) -> void:
	var route := RouteLibrary.load_route(RouteLibrary.list()[0].id)
	var rng := RandomNumberGenerator.new()
	for far in [1200.0, 2500.0]:
		for peak in Scenery.peaks(route, 0, 50, rng, 40, far):
			var at: Vector3 = peak[1].origin
			var centre: Vector3 = route.pos[peak[0]]
			var reach := Vector2(at.x - centre.x, at.z - centre.z).length()
			t.check(reach >= Scenery.PEAK_DISTANCE[0] - 1.0 and reach <= far - Scenery.PEAK_MARGIN + 1.0,
				"a peak %d m off the road with the far plane at %d m" % [reach, far])


func test_models_share_materials(t) -> void:
	var near := Scenery.mesh_of(load("res://assets/models/tree_round.glb"))
	var far := Scenery.mesh_of(load("res://assets/models/tree_round_far.glb"))
	var slots := {}
	for mesh in [near, far]:
		for s in mesh.get_surface_count():
			var m: Material = mesh.surface_get_material(s)
			t.check(m == Scenery.material("solid") or m == Scenery.material("foliage"), "a tree surface is on its own material")
			slots[m] = true
	t.check(slots.size() == 2, "the near and far tree use just the solid and foliage materials, got %d" % slots.size())


func test_props_clear_of_the_asphalt(t) -> void:
	var route := Route.generated(1)  # winding, so the inside of bends is checked too
	var close := []
	for area in Areas.DEFS:
		for name in Areas.DEFS[area].props:
			var nearest: float = Areas.DEFS[area].props[name][1]
			for i in range(10, 3000, 7):  # from 10: the segments below start 6 samples back
				for side in [-1.0, 1.0]:
					var at := Scenery.point(route, i, side * nearest)
					var gap := INF
					for j in range(i - 6, i + 7):
						var a := Vector2(route.pos[j].x, route.pos[j].z)
						var b := Vector2(route.pos[j + 1].x, route.pos[j + 1].z)
						gap = minf(gap, Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, b).distance_to(Vector2(at.x, at.z)))
					if gap < 3.3:  # the 3 m half-width and a little room for the model
						close.append("%s %s %.2f m" % [area, name, gap])
	t.check(close.is_empty(), "props between the road edges: %s" % str(close.slice(0, 5)))


func test_chunk_detail(t) -> void:
	t.check([4, 5, 6].all(func(c): return Scenery.near(c, 5)), "the chunk behind, this one and the next are near")
	t.check(not Scenery.near(7, 5) and not Scenery.near(8, 5) and not Scenery.near(3, 5), "the others are far")
	for name in Areas.prop_names():
		var far: bool = exists(name + "_far") or name in Scenery.FAR_AS_IS
		t.check(far or name not in FAR_BUDGETS, "%s is a tree, bush or building but has no far version" % name)


func test_village_layout(t) -> void:
	var route := Route.generated(2)
	var village := {"start": 300, "end": 345}
	var items := Scenery.village_layout(route, village)
	t.check(items == Scenery.village_layout(route, village), "the same village is laid out the same way")
	var kinds := {}
	for item in items:
		kinds[item[0]] = kinds.get(item[0], 0) + 1
		t.check(item[1] >= village.start and item[1] <= village.end, "%s at sample %.1f is outside the village" % [item[0], item[1]])
		t.check(absf(item[2]) >= Scenery.SIDEWALK[0] + 0.5, "%s stands on the road at %.1f m" % [item[0], item[2]])
		t.check(item[0] in Scenery.VILLAGE_KINDS and BUDGETS.has(item[0]), "%s is not a village model with a budget" % item[0])
	t.check(kinds.get("church", 0) == 1, "one church")
	t.check(kinds.get("lamp_post", 0) >= 10, "lamp posts every 25 m, got %d" % kinds.get("lamp_post", 0))
	var houses: int = Scenery.VILLAGE_HOUSES.reduce(func(n, k): return n + kinds.get(k, 0), 0)
	t.check(houses >= 30, "houses on both sides of a 450 m village, got %d" % houses)



## Most triangles of the rider, its items and the generic bike (rider-visual-overhaul design, section 8).
const RIDER_BUDGETS := {"res://assets/models/rider.glb": 6000, "res://assets/models/bike_generic.glb": 6000,
	"res://assets/rider/helmet_road.glb": 1500, "res://assets/rider/helmet_aero.glb": 1500,
	"res://assets/rider/helmet_urban.glb": 1500, "res://assets/rider/cap.glb": 1500, "res://assets/rider/beanie.glb": 1500,
	"res://assets/rider/glasses_sport.glb": 800, "res://assets/rider/glasses_round.glb": 800,
	"res://assets/rider/shoes.glb": 1000}


## Every mesh of a scene (the bike and shoes have several nodes).
static func meshes_of(path: String) -> Array:
	var scene: Node = load(path).instantiate()
	var meshes := scene.find_children("*", "MeshInstance3D").map(func(m): return m.mesh)
	scene.free()
	return meshes


static func surface_names(mesh: Mesh) -> Array:
	return range(mesh.get_surface_count()).map(func(s): return mesh.surface_get_material(s).resource_name)


func test_rider_within_budget(t) -> void:
	for path in RIDER_BUDGETS:
		var tris := 0
		for mesh: Mesh in meshes_of(path):
			for s in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(s)
				var indices = arrays[Mesh.ARRAY_INDEX]
				tris += (indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
		t.check(tris <= RIDER_BUDGETS[path], "%s has %d triangles, budget %d" % [path, tris, RIDER_BUDGETS[path]])


func test_rider_surfaces_recolour_by_name(t) -> void:
	var body: Array = surface_names(meshes_of(RiderRig.RIDER_PATH)[0])
	for name in RiderRig.SURFACES:
		t.check(name in body, "the rider has a %s surface (has %s)" % [name, body])
	var bike: Node = load(BikeCatalog.GENERIC_PATH).instantiate()
	t.check("frame" in surface_names(bike.get_node("Frame").mesh), "the generic bike's Frame has a frame surface")
	bike.free()


func test_rider_parts_carry_ao_and_detail_uvs(t) -> void:
	for path in RIDER_BUDGETS:
		for mesh: Mesh in meshes_of(path):
			for s in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(s)
				t.check(arrays[Mesh.ARRAY_COLOR] != null, "%s surface %d has baked AO colours" % [path, s])
				t.check(arrays[Mesh.ARRAY_TEX_UV] != null, "%s surface %d has detail UVs" % [path, s])
