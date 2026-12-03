extends RefCounted


## A climbing switchback: 200 m north at 8 %, a 15 m-radius turn, 200 m back south 30 m to the east, still climbing.
static func switchback() -> Route:
	var route := Route.new()
	route.name = "Switchback"
	var leg := 200.0
	var arc := PI * 15.0
	var s := 0.0
	while s <= 2.0 * leg + arc:
		var p: Vector3
		if s < leg:
			p = Vector3(0.0, 0.0, -s)
		elif s < leg + arc:
			var a := (s - leg) / 15.0
			p = Vector3(15.0 - 15.0 * cos(a), 0.0, -leg - 15.0 * sin(a))
		else:
			p = Vector3(30.0, 0.0, -leg + (s - leg - arc))
		p.y = 0.08 * s
		route.pos.append(p)
		s += Route.STEP
	route.distance = s - Route.STEP
	return route


static func areas_of(route: Route, area: String) -> Array[String]:
	var areas: Array[String] = []
	for c in ceili(route.pos.size() / float(Areas.CHUNK_SAMPLES)):
		areas.append(area)
	return areas


func test_heights_repeat(t) -> void:
	var route := Route.generated(5)
	var areas := Areas.along(route)
	var first := []
	for i in range(0, 600, 37):
		for offset in [-140.0, -19.0, 5.0, 42.0, 400.0]:
			first.append(Terrain.height(route, areas, i, offset))
	Terrain.height(switchback(), areas_of(switchback(), "forest"), 3, 20.0)  # another route in between
	var again := []
	for i in range(0, 600, 37):
		for offset in [-140.0, -19.0, 5.0, 42.0, 400.0]:
			again.append(Terrain.height(route, areas, i, offset))
	t.check(first == again, "the same route gives the same heights")
	t.check(Terrain.height(route, areas, 100, 42.0) != Terrain.height(Route.generated(6), Areas.along(Route.generated(6)), 100, 42.0),
		"another route has other hills")


func test_shoulder_at_road_level(t) -> void:
	var route := Route.generated(5)
	var areas := areas_of(route, "mountain")
	for i in range(0, 2000, 13):
		for offset in [3.0, 3.3, 3.6, -3.0, -3.6]:
			t.check(Terrain.height(route, areas, i, offset) == 0.0, "shoulder off road level at %d, %.1f m" % [i, offset])
		var ditch := Terrain.height(route, areas, i, Terrain.DITCH)
		t.check(ditch <= -0.3 and ditch >= -0.6, "ditch %.2f m deep at %d" % [ditch, i])


func test_hairpin_ground_below_other_leg(t) -> void:
	var route := switchback()
	var areas := areas_of(route, "mountain")
	var checked := 0
	for i in route.pos.size():
		for column in Terrain.COLUMNS:
			for side in [-1.0, 1.0]:
				var at := Scenery.point(route, i, side * column)
				at.y = route.pos[i].y + Terrain.height(route, areas, i, side * column)
				var own := Vector2(route.pos[i].x - at.x, route.pos[i].z - at.z).length()
				for j in route.pos.size():
					var off := Vector2(route.pos[j].x - at.x, route.pos[j].z - at.z).length()
					if off < Terrain.SHOULDER and off < own - 1.0:  # under the other leg's road or shoulder
						checked += 1
						t.check(at.y <= route.pos[j].y - Terrain.GAP + 0.001,
							"ground %.2f m under the road at sample %d, from %d at %.0f m" % [at.y - route.pos[j].y, j, i, side * column])
	t.check(checked > 0, "some ground lies under the other leg")


func test_mountain_rises_above_road(t) -> void:
	var route := Route.generated(5)
	var above := 0.0
	for i in range(0, 500, 5):
		for column in Terrain.COLUMNS:
			above = maxf(above, Terrain.height(route, areas_of(route, "mountain"), i, column))
	t.check(above > 5.0, "a mountain stretch rises above the road, highest %.1f m" % above)
	var fields := 0.0
	for i in range(0, 500, 5):
		for column in Terrain.COLUMNS.slice(0, 11):  # up to 90 m, before the horizon growth
			fields = maxf(fields, Terrain.height(route, areas_of(route, "fields"), i, column))
	t.check(fields <= Areas.DEFS.fields.rise + 0.001, "fields rise at most %.0f m, got %.1f" % [Areas.DEFS.fields.rise, fields])
