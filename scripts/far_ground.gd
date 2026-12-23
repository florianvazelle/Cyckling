class_name FarGround
## Real ground beyond the route's terrain strip (real-terrain): square tiles of map pack heights out to the camera's
## far plane, so the hills and valleys around a route are the real ones. Within Terrain.NEAR of any part of the
## route the tiles sink out of sight under the strip (and under any road cut); the strip has the detail there, and
## past NEAR it dives under the tiles instead.

const TILE := 1500.0  # m on a side
const STEP := 60.0  # m between vertices; the pack's own grid is 90 m
const SINK := 40.0  # m below the real ground, for the tiles under the strip and the strip under the tiles
const RISE_FROM := 50.0  # m from the route where the tiles start rising, level with real ground by Terrain.NEAR
const LATTICE := 500.0  # m between the points that set the height base and colour, shared by neighbouring tiles
const NEAR_EVERY := 3  # route samples used for the distance to the route (30 m apart)
const LATTICE_EVERY := 20  # route samples searched for a lattice point's nearest (200 m apart)

static var _route: Route
static var _lattice := {}  # Vector2i -> [height base, colour]


## Tile keys whose square comes within reach of a local point.
static func keys_near(at: Vector3, reach: float) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	var c := Vector2(at.x, at.z)
	for x in range(floori((c.x - reach) / TILE), floori((c.x + reach) / TILE) + 1):
		for z in range(floori((c.y - reach) / TILE), floori((c.y + reach) / TILE) + 1):
			var square := Rect2(Vector2(x, z) * TILE, Vector2.ONE * TILE)
			var nearest := c.clamp(square.position, square.end)
			if nearest.distance_to(c) <= reach:
				keys.append(Vector2i(x, z))
	return keys


## The tile's ground mesh, or null where no pack has any of it.
static func build(route: Route, areas: Array[String], key: Vector2i, material: Material) -> MeshInstance3D:
	if route != _route:
		_route = route
		_lattice = {}
	var n := int(TILE / STEP) + 1
	var origin := Vector2(key) * TILE
	var strip := Terrain.NEAR
	# Distance to the route, splatted from each nearby sample onto the vertices it can reach.
	var gap := PackedFloat32Array()
	gap.resize(n * n)
	gap.fill(INF)
	var box := Rect2(origin, Vector2.ONE * TILE).grow(strip)
	var cells := ceili(strip / STEP)
	for j in range(0, route.pos.size(), NEAR_EVERY):
		var p := Vector2(route.pos[j].x, route.pos[j].z)
		if not box.has_point(p):
			continue
		var cx := roundi((p.x - origin.x) / STEP)
		var cz := roundi((p.y - origin.y) / STEP)
		for z in range(maxi(cz - cells, 0), mini(cz + cells, n - 1) + 1):
			for x in range(maxi(cx - cells, 0), mini(cx + cells, n - 1) + 1):
				var d := p.distance_to(origin + Vector2(x, z) * STEP)
				if d < gap[z * n + x]:
					gap[z * n + x] = d
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := PackedFloat32Array()
	var any := false
	for z in n:
		for x in n:
			var at := Vector3(origin.x + x * STEP, 0.0, origin.y + z * STEP)
			var base := _base(route, areas, at)
			at.y = Terrain.pack_height(route, at)
			heights.append(at.y)
			if is_nan(at.y):
				at.y = 0.0
			else:
				any = true
				at.y += base[0] - SINK * (1.0 - smoothstep(RISE_FROM, strip, gap[z * n + x]))
			var tint: Color = base[1]
			tint.a = 0.0  # no gravel
			st.set_color(tint)
			st.set_uv2(Vector2.ZERO)  # no edge fade: the far plane fades it
			st.add_vertex(at)
	if not any:
		return null
	for z in n - 1:
		for x in n - 1:
			var a := z * n + x
			var quad := [a, a + 1, a + n, a + 1, a + n + 1, a + n]  # x east, z south: clockwise from above, as the strip
			if is_nan(heights[a]) or is_nan(heights[a + 1]) or is_nan(heights[a + n]) or is_nan(heights[a + n + 1]):
				continue  # off the packs
			for v in quad:
				st.add_index(v)
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## [height base, colour] at a local point: blended from the lattice points round it, so tiles meet without a seam.
static func _base(route: Route, areas: Array[String], at: Vector3) -> Array:
	var u := at.x / LATTICE
	var v := at.z / LATTICE
	var k := Vector2i(floori(u), floori(v))
	var tx := u - k.x
	var tz := v - k.y
	var top := _corner(route, areas, k)
	var top_r := _corner(route, areas, k + Vector2i(1, 0))
	var bottom := _corner(route, areas, k + Vector2i(0, 1))
	var bottom_r := _corner(route, areas, k + Vector2i(1, 1))
	return [
		lerpf(lerpf(top[0], top_r[0], tx), lerpf(bottom[0], bottom_r[0], tx), tz),
		(top[1] as Color).lerp(top_r[1], tx).lerp((bottom[1] as Color).lerp(bottom_r[1], tx), tz),
	]


static func _corner(route: Route, areas: Array[String], k: Vector2i) -> Array:
	if not _lattice.has(k):
		var p := Vector2(k) * LATTICE
		var best := 0
		var best_d := INF
		for j in range(0, route.pos.size(), LATTICE_EVERY):
			var d := p.distance_squared_to(Vector2(route.pos[j].x, route.pos[j].z))
			if d < best_d:
				best_d = d
				best = j
		_lattice[k] = [Terrain.real_base(route, best), Areas.ground(areas, route.name, best, 1.0, false)]
	return _lattice[k]
