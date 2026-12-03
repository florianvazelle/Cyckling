extends Control
## "Who's riding?": picks the active profile, or adds one. Opened at launch with 2+ profiles and by the round rider button on Home.


func _ready() -> void:
	var box := UI.screen(self, "Who's riding?")
	var center := CenterContainer.new()
	center.size_flags_vertical = SIZE_EXPAND_FILL
	var area := UI.scroll(box)  # scrolls in small windows, so the footer stays on screen
	area.size_flags_vertical = SIZE_EXPAND_FILL  # and stays centred in large ones
	area.add_child(center)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 10)
	card.custom_minimum_size.x = 340
	center.add_child(card)
	for p in Profile.profiles:
		var button := UI.menu_button(card, "", func():
			Profile.use_profile(p.id)
			UI.go(get_tree(), "main_menu"), p.id == Profile.active_id)
		button.text = p.name.to_upper()  # a rider's name, not UI text: never translated
		if p.id == Profile.active_id:
			button.name = "Main"  # focused first, so Enter keeps the current rider
	if Profile.profiles.size() >= RiderProfile.MAX_PROFILES:
		UI.footer(box, UI.go.bind(get_tree(), "main_menu"))
		return
	var adding := UI.card(card)  # a panel, so the add field reads over the picture
	UI.section(adding, "Add profile")
	var row := UI.row(adding, 8)
	var input := LineEdit.new()
	input.placeholder_text = "Name"
	input.max_length = RiderProfile.NAME_MAX
	input.custom_minimum_size.y = UI.MIN_TOUCH
	input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(input)
	var error := UI.error_label(adding)
	var add := func():
		error.text = Profile.add_profile(input.text)
		if error.text == "":
			UI.go(get_tree(), "main_menu")
	input.text_submitted.connect(func(_text): add.call())
	UI.button(row, "Add", add)
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))
