extends RefCounted


func test_durations(t) -> void:
	t.check(UI.FAST < UI.BASE and UI.BASE < UI.SLOW and UI.SLOW <= 0.4, "fast < base < slow, all at most 0.4 s")


func test_reduce_motion_hides_at_once(t) -> void:
	var profile := RiderProfile.new()
	profile.name = "Profile"
	profile.data = profile.data.duplicate()
	profile.data.reduce_motion = true
	t.root.add_child(profile)
	var card := PanelContainer.new()
	t.root.add_child(card)
	t.check(not UI.motion_ok(card), "reduce motion turns motion off")
	UI.fade_visible(card, false)
	t.check(not card.visible and card.modulate.a == 1.0, "hidden at once, at full alpha for when it shows again")
	UI.fade_visible(card, true)
	t.check(card.visible and not card.has_meta("fade"), "shown at once, no tween")
	card.free()
	profile.free()
	t.check(UI.motion_ok(), "motion is on without a profile")



func test_fade_out_of_tree(t) -> void:
	var card := PanelContainer.new()
	UI.fade_visible(card, false)
	UI.fade_visible(card, false)
	t.check(not card.visible and not card.has_meta("fade"), "a node outside the tree hides at once, and a repeat is a no-op")
	UI.fade_visible(card, true)
	t.check(card.visible and card.modulate.a == 1.0, "and shows at once")
	card.free()
