extends Control
## Who made what: every bundled bike with its author, source and licence (CC-BY asks for this), and the rider's rig.

## Fixed lines: [title, author, source, licence].
const FIXED := [["Rider skeleton (human template)", "Scott Petrovic, Mesh2Motion", "https://github.com/scottpetrovic/mesh2motion-app", "CC0 1.0"],
	["Barlow fonts", "The Barlow Project Authors", "https://github.com/jpt/barlow", "SIL OFL 1.1"],
	["Godot Engine", "Godot Engine contributors", "https://godotengine.org", "MIT"]]


func _ready() -> void:
	var box := UI.screen(self, "Credits")
	var list := UI.scroll(box)
	var bikes := BikeCatalog.list().slice(1)  # the generic bike is ours
	UI.section(list, "Bikes")
	if bikes.is_empty():
		UI.label(list, "Only the generic bike is bundled; it was made for Cyckling.", "MutedLabel")
	for bike in bikes:
		_entry(list, bike.title, bike.author, bike.source, BikeCatalog.LICENCES[bike.licence])
	var maps := RidePacks.credits()
	if maps:
		UI.section(list, "Maps")
		for line in maps:
			var credit := UI.label(UI.card(list), "", "MutedLabel")
			credit.text = line
			credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			credit.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	UI.section(list, "Rider and app")
	for line in FIXED:
		_entry(list, line[0], line[1], line[2], line[3])
	UI.footer(box, UI.go.bind(get_tree(), "main_menu"))


## Title, then "author · licence" and the source link, which is not translated.
func _entry(parent: Control, title: String, author: String, source: String, licence: String) -> void:
	var card := UI.card(parent)
	UI.label(card, title, "SectionLabel")
	var by := UI.label(card, "%s · %s" % [author, licence], "MutedLabel")
	by.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	var link := LinkButton.new()
	link.text = source
	link.uri = source
	link.custom_minimum_size.y = UI.MIN_TOUCH  # a comfortable tap target
	link.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	card.add_child(link)
