class_name Scenery
## The scenery models scattered along a route, and where they go. Kept apart from FreeRideWorld so tests can read it.

## Models that run along X and are turned to follow the road.
const ALONG_ROAD := ["fence", "stone_wall", "field_gate", "signpost"]
## Buildings keep their modelled size (no random scale), so doors and windows stay true to the rider.
const BUILDINGS := ["house", "barn", "farmhouse", "chalet", "stone_hut"]
## Models drawn as they are in far chunks: distant peaks, and vine rows, which are already lean and make a vineyard.
## Other kinds without a "<name>_far" model are hidden in far chunks.
const FAR_AS_IS := ["peak", "vine_row"]
## Grass clumps on the verge: offsets from the centre (m), and clumps per chunk per metre of the preset's grass radius.
const GRASS_BAND := [3.8, 10.0]
const GRASS_PER_RADIUS := 100
## Village crossings: house fronts sit on the far side of a sidewalk; models face +Z, which the world turns to the road.
const VILLAGE_HOUSES := ["village_house", "village_house_2", "house"]
const VILLAGE_KINDS := ["village_house", "village_house_2", "house", "church", "lamp_post", "bench", "planter"]
const HOUSE_OFFSET := [10.0, 12.0]
const HOUSE_SPACING := [12.0, 20.0]
const CHURCH_OFFSET := 20.0
const LAMP_OFFSET := 5.4
const LAMP_SPACING := 25.0
const SIDEWALK := [3.42, 5.6]  # from the kerb stone to the sidewalk's outer edge, raised KERB above the road; lamps stand on it
const KERB := 0.12
const GUTTER := 0.3  # concrete channel between the road edge and the kerb face, outside the rideable width
## Other props and grass keep this far from the road in a village.
const VILLAGE_CLEAR := 30.0
## Kilometre stones stand this far right of the road centre, just off the 3 m half-width.
const KM_MARKER_OFFSET := 3.6
## Roadside tree lines: offset from the centre, gap between trees and stretch length (m), on High.
const LINE_OFFSET := 5.5
const LINE_SPACING := [12.0, 15.0]
const LINE_LENGTH := [100.0, 300.0]
## Distant peaks: distance from the road (m), kept this far inside the camera's far plane, and height and width (m).
const PEAK_DISTANCE := [600.0, 1500.0]
const PEAK_MARGIN := 100.0
const PEAK_HEIGHT := [180.0, 380.0]
const PEAK_WIDTH := [1.6, 2.4]  # times the height
## Vine rows: offsets from the centre on each side, and each model's length along the road (m).
const ROW_OFFSETS := [9.0, 11.5, 14.0]
const ROW_LENGTH := 8.0


static var _materials := {}


## The model's mesh, with its "solid" and "foliage" surfaces on the shared materials, so every chunk and kind
## reuses two materials and two shaders.
static func mesh_of(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var mesh: Mesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	root.free()
	for s in mesh.get_surface_count():
		var imported := mesh.surface_get_material(s)
		if imported and imported.resource_name in ["solid", "foliage"]:
			mesh.surface_set_material(s, material(imported.resource_name))
	return mesh


## A shared scenery material: "solid" (the atlas times the baked AO), "foliage" (alpha-tested, two-sided cards that
## sway) or "grass" (foliage that thins out with distance; the world sets its grass_radius).
static func material(slot: String) -> Material:
	if not _materials.has(slot):
		var atlas: Texture2D = load("res://assets/textures/atlas.png")
		if slot == "solid":
			var solid := StandardMaterial3D.new()
			solid.albedo_texture = atlas
			solid.vertex_color_use_as_albedo = true
			solid.roughness = 0.9
			solid.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_materials[slot] = solid
		else:
			var foliage := ShaderMaterial.new()
			foliage.shader = load("res://assets/shaders/foliage.gdshader")
			foliage.set_shader_parameter("atlas", atlas)
			_materials[slot] = foliage
	return _materials[slot]


## Whether chunk c gets full detail while the rider is in chunk current: the one behind, this one and the next.
## Chunks further ahead are far: simpler models, no small props or grass, no shadows. A chunk turns near 500 m ahead
## of the rider, deep in the haze, so on a straight road nothing nearer than that changes shape.
static func near(c: int, current: int) -> bool:
	return c >= current - 1 and c <= current + 1


## Point at a lateral offset from the centre line at sample i; positive is the rider's right.
static func point(route: Route, i: int, offset: float) -> Vector3:
	var dir := route.pos[mini(i + 1, route.pos.size() - 1)] - route.pos[maxi(i - 1, 0)]
	var right := Vector3(-dir.z, 0.0, dir.x).normalized()
	return route.pos[i] + right * offset


## Like point, but on the inside of a turn the offset stops short of the turn's centre, so the road edge never folds.
static func edge(route: Route, i: int, offset: float) -> Vector3:
	var last := route.pos.size() - 1
	if i <= 0 or i >= last:
		return point(route, i, offset)
	var d1 := route.pos[i] - route.pos[i - 1]
	var d2 := route.pos[i + 1] - route.pos[i]
	d1.y = 0.0
	d2.y = 0.0
	var turn := d1.angle_to(d2)
	var inner := signf(d2.dot(Vector3(-d1.z, 0.0, d1.x)))  # +1 turning right, the rider's right is inside
	if turn > 0.001 and signf(offset) == inner:
		# Each corner may use half of its shorter segment; on gentle bends this is the turn radius.
		var limit := 0.5 * minf(d1.length(), d2.length()) / tan(turn * 0.5)
		offset = inner * minf(absf(offset), maxf(0.3, limit))
	# Across the corner's bisector, not the chord: with unequal segments the chord puts the inner point on the wrong side.
	var dir := d1.normalized() + d2.normalized()
	if dir.length() < 0.01:  # a full reversal
		dir = d1
	return route.pos[i] + Vector3(-dir.z, 0.0, dir.x).normalized() * offset


## How to split the quad between a sample (a0 left of b0) and the next (a1, b1) so both triangles face up:
## 0 along b0–a1, 1 along a0–b1 (a concave quad on a sharp corner), -1 neither (the quad is folded).
static func diagonal(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3) -> int:
	if _up(a0, a1, b0) and _up(b0, a1, b1):
		return 0
	if _up(a0, a1, b1) and _up(a0, b1, b0):
		return 1
	return -1


## Whether a triangle wound in this order faces up when seen from above.
static func _up(a: Vector3, b: Vector3, c: Vector3) -> bool:
	return (b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x) > 0.0


## A kilometre stone for each whole km whose sample lies in [a, b), on the right edge with its plate (+Z) to the road.
static func km_markers(route: Route, a: int, b: int) -> Array[Transform3D]:
	var markers: Array[Transform3D] = []
	for km in range(1, int(route.distance / 1000.0) + 1):
		var i := roundi(route.index_at(km * 1000.0))
		if i >= a and i < b:
			var at := point(route, i, KM_MARKER_OFFSET)
			markers.append(Transform3D(Basis.looking_at(at - route.pos[i]), at))
	return markers


## Where a line of trees stands in samples a..b: one stretch of 100–300 m (times scale) in the chunk, a tree every
## 12–15 m, on the left, the right or both sides. Entries are [sample (fractional), offset].
static func line_spots(route: Route, a: int, b: int, rng: RandomNumberGenerator, scale: float) -> Array:
	var spots := []
	var span := (b - a) * route.step
	var length := minf(rng.randf_range(LINE_LENGTH[0], LINE_LENGTH[1]) * scale, span)
	var start := a * route.step + rng.randf_range(0.0, span - length)
	var sides: Array = [[-1.0], [1.0], [-1.0, 1.0]][rng.randi() % 3]
	var d := start
	while d <= start + length:
		for side in sides:
			spots.append([route.index_at(d), side * LINE_OFFSET])
		d += rng.randf_range(LINE_SPACING[0], LINE_SPACING[1])
	return spots


## Vine rows parallel to the road in samples a..b: one every ROW_LENGTH, at each offset on both sides.
## Entries are [sample (fractional), offset].
static func row_spots(route: Route, a: int, b: int, offsets: Array) -> Array:
	var spots := []
	var d := a * route.step + ROW_LENGTH / 2
	while d < b * route.step:
		var i := route.index_at(d)
		for offset in offsets:
			spots.append_array([[i, -offset], [i, offset]])
		d += ROW_LENGTH
	return spots


## Vine row offsets at a preset: Low keeps the two nearest.
static func row_offsets(preset: String) -> Array:
	return ROW_OFFSETS.slice(0, 2) if preset == "low" else ROW_OFFSETS


## Point at a fractional sample, between point(i) and point(i + 1).
static func point_at(route: Route, i: float, offset: float) -> Vector3:
	var i0 := mini(int(i), route.pos.size() - 2)
	return point(route, i0, offset).lerp(point(route, i0 + 1, offset), i - i0)


## Distant peaks for a chunk: count transforms of the 1 m peak model, scaled to hundreds of metres, on either side
## beyond the ground, sunk a little so their bases hide below the horizon. far is the camera's far plane.
## Entries are [sample, transform].
static func peaks(route: Route, a: int, b: int, rng: RandomNumberGenerator, count: int, far: float) -> Array:
	var placed := []
	for k in count:
		var i := rng.randi_range(a, b - 1)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var reach := rng.randf_range(PEAK_DISTANCE[0], minf(PEAK_DISTANCE[1], far - PEAK_MARGIN))
		var height := rng.randf_range(PEAK_HEIGHT[0], PEAK_HEIGHT[1])
		var width := height * rng.randf_range(PEAK_WIDTH[0], PEAK_WIDTH[1])
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(width, height, width))
		placed.append([i, Transform3D(basis, point(route, i, side * reach) + Vector3.DOWN * 40.0)])
	return placed


## Where a village's buildings and street furniture stand: [kind, sample (fractional), offset] entries, from the route
## alone. House rows on both sides with a few gaps, one church near the middle, lamp posts every 25 m on alternate
## sides, and benches and planters on the sidewalk.
static func village_layout(route: Route, village: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([route.name, village.start])
	var items := []
	var first: float = village.start * route.step
	var last: float = village.end * route.step
	var middle := (first + last) / 2.0
	var church_side := -1.0 if rng.randf() < 0.5 else 1.0
	items.append(["church", route.index_at(middle), church_side * CHURCH_OFFSET])
	for side in [-1.0, 1.0]:
		var d := first + rng.randf_range(0.0, 8.0)
		while d < last - 6.0:
			var clear_of_church: bool = side != church_side or absf(d - middle) > 14.0
			if clear_of_church and rng.randf() < 0.85:
				var kind: String = VILLAGE_HOUSES[rng.randi() % VILLAGE_HOUSES.size()]
				items.append([kind, route.index_at(d), side * rng.randf_range(HOUSE_OFFSET[0], HOUSE_OFFSET[1])])
			d += rng.randf_range(HOUSE_SPACING[0], HOUSE_SPACING[1])
	var lamp := 0
	var d := first + LAMP_SPACING / 2.0
	while d < last:
		var side := -1.0 if lamp % 2 == 0 else 1.0
		items.append(["lamp_post", route.index_at(d), side * LAMP_OFFSET])
		if rng.randf() < 0.4:
			items.append(["bench" if rng.randf() < 0.5 else "planter", route.index_at(d + 5.0), -side * 4.5])
		lamp += 1
		d += LAMP_SPACING
	return items

