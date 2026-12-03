class_name RiderLook
## The rider's look, saved in the active profile's look.json: {head, glasses, jersey, pattern, shorts, shoes, skin,
## bike, bike_color}. Ids come from data/rider_items.json and the bike catalogue; an unknown id falls back to that
## field's default (the first item, or the generic bike) without touching the other fields.

const ITEMS_PATH := "res://data/rider_items.json"
const FIELDS := ["head", "glasses", "jersey", "pattern", "shorts", "shoes", "skin", "bike_color"]

## Re-pointed at the active profile's folder by RiderProfile.use_profile.
static var path := "user://look.json"
static var _items := {}


static func items() -> Dictionary:
	if _items.is_empty():
		_items = JsonFile.read(ITEMS_PATH)
	return _items


static func defaults() -> Dictionary:
	var look := {"bike": BikeCatalog.GENERIC}
	for field in FIELDS:
		look[field] = items()[field][0].id
	return look


## The item of a field with that id, or {} when there is none.
static func item(field: String, id: String) -> Dictionary:
	for entry in items().get(field, []):
		if entry.id == id:
			return entry
	return {}


## The saved look, each unknown or missing field replaced by its default.
static func load_look() -> Dictionary:
	var look := defaults()
	var stored = JsonFile.read(path)
	if not stored is Dictionary:
		return look
	for field in FIELDS:
		if stored.get(field) is String and not item(field, stored[field]).is_empty():
			look[field] = stored[field]
	if stored.get("bike") is String and BikeCatalog.has(stored.bike):
		look.bike = stored.bike
	return look


static func save(look: Dictionary) -> void:
	var err := JsonFile.write(path, look)
	if err != OK:
		push_error("Cannot save the rider's look: %s" % error_string(err))


## Dresses a rider rig: bike, colours, head item and glasses. The frame colour only applies to the generic bike.
static func apply(look: Dictionary, rig: RiderRig) -> void:
	rig.set_bike(look.bike)
	rig.set_color("jersey", Color(item("jersey", look.jersey).color), look.pattern)
	for field in ["shorts", "shoes", "skin"]:
		rig.set_color(field, Color(item(field, look[field]).color))
	if rig.bike_id == BikeCatalog.GENERIC:
		rig.set_color("frame", Color(item("bike_color", look.bike_color).color))
	rig.wear("head", item("head", look.head).model)
	rig.wear("glasses", item("glasses", look.glasses).model)
