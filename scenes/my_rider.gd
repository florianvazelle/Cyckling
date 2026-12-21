extends Control
## My rider: a turning preview of the rider on their bike and a row of choices per part of the look.
## Every choice shows at once; the look is saved when the screen is left.

## [look field, caption] in screen order; the bike colour row only shows for the generic bike.
const ROWS := [["head", "Head"], ["glasses", "Glasses"], ["jersey", "Jersey"], ["pattern", "Pattern"],
	["shorts", "Shorts"], ["shoes", "Shoes"], ["skin", "Skin"], ["bike", "Bike"], ["bike_color", "Bike colour"]]
const MAX_CHIPS := 8
const TURN_SPEED := 0.4  # radians a second

var _look := RiderLook.load_look()
var _rig: RiderRig
var _bike_color_row: Control


func _ready() -> void:
	var box := UI.screen(self, "My rider")
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 16)
	box.add_child(columns)
	columns.add_child(_preview())
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	var choices := VBoxContainer.new()
	choices.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(choices)
	for row in ROWS:
		var section := VBoxContainer.new()
		choices.add_child(section)
		UI.label(section, row[1], "SectionLabel")
		var options := _options(row[0])
		if options.size() > MAX_CHIPS:
			_dropdown(section, row[0], options)
		else:
			_chips(section, row[0], options)
		if row[0] == "bike_color":
			_bike_color_row = section
	_bike_color_row.visible = _look.bike == BikeCatalog.GENERIC
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))


func _exit_tree() -> void:
	RiderLook.save(_look)


func _process(delta: float) -> void:
	_rig.rotate_y(TURN_SPEED * delta)
	_rig.update(delta, 80.0, 7.0, 150.0, Profile.data.ftp_w, 0.0, false)


## [id, name] pairs of one field.
func _options(field: String) -> Array:
	if field == "bike":
		var bikes := BikeCatalog.list()
		var kg := bikes.map(func(b): return BikeCatalog.weight(b.id))
		var differ := kg.any(func(w): return w != kg[0])  # one weight for all says nothing
		return range(bikes.size()).map(func(i):
			var name := ("%s %s" % [bikes[i].brand, bikes[i].model]).strip_edges()
			return [bikes[i].id, "%s · %s" % [tr(name), Profile.format_weight(kg[i])] if differ else name])
	return RiderLook.items()[field].map(func(i): return [i.id, i.name])


func _chips(parent: Control, field: String, options: Array) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)
	var chips := {}
	for option in options:
		chips[option[0]] = UI.chip(flow, option[1], _look[field] == option[0], func(_on):
			for other in chips:
				chips[other].set_pressed_no_signal(other == option[0])
			_choose(field, option[0]))


func _dropdown(parent: Control, field: String, options: Array) -> void:
	var list := OptionButton.new()
	for option in options:
		list.add_item(option[1])
	list.selected = maxi(options.map(func(o): return o[0]).find(_look[field]), 0)
	list.item_selected.connect(func(index): _choose(field, options[index][0]))
	parent.add_child(list)


func _choose(field: String, id: String) -> void:
	_look[field] = id
	RiderLook.apply(_look, _rig)
	_bike_color_row.visible = _look.bike == BikeCatalog.GENERIC


## The rider on their bike in a small studio of its own.
func _preview() -> Control:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.custom_minimum_size = Vector2(220, 150) if UI.is_compact(get_viewport().get_visible_rect().size) else Vector2(300, 260)
	container.size_flags_horizontal = SIZE_EXPAND_FILL
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	container.add_child(viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.7)
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	viewport.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 35, 0)
	viewport.add_child(light)
	_rig = RiderRig.new()
	RiderLook.apply(_look, _rig)
	viewport.add_child(_rig)
	var camera := Camera3D.new()
	camera.fov = 40.0
	viewport.add_child(camera)
	var eye := Vector3(3.6, 1.6, 1.2)
	camera.transform = Transform3D(Basis.looking_at(Vector3(0, 0.85, 0) - eye), eye)
	return container
