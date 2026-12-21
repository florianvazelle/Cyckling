class_name BikeCatalog
## The bundled bikes: the generic low-poly bike, plus every assets/bikes/<id>/ holding a bike.glb and an asset.json
## {brand, model, author, source, licence, title, optional marker offsets}. Only complete CC0 / CC-BY records are offered.

const GENERIC := "generic"
const GENERIC_PATH := "res://assets/models/bike_generic.glb"
const DIR := "res://assets/bikes"
const DEFAULT_KG := 9.0
const FIELDS := ["brand", "model", "author", "source", "licence", "title"]
## Accepted licences (SPDX id) and how the credits name them.
const LICENCES := {"CC0-1.0": "CC0 1.0", "CC-BY-4.0": "CC BY 4.0"}
## Nodes every bike has; Saddle and Bars may instead come from asset.json offsets {"saddle": [x, y, z], "bars": [...]}.
const MARKERS := ["Saddle", "Bars", "Crank", "WheelFront", "WheelRear"]
const SPINNING := ["Crank", "WheelFront", "WheelRear"]


## Records that can be offered, the generic bike first.
static func list() -> Array:
	var bikes := [{"id": GENERIC, "brand": "", "model": "Generic bike"}]
	for id in folders():
		var record := read(id)
		if errors(record).is_empty():
			bikes.append(record)
	return bikes


static func folders() -> Array:
	return Array(DirAccess.get_directories_at(DIR)) if DirAccess.dir_exists_absolute(DIR) else []


static func has(id: String) -> bool:
	return list().any(func(b): return b.id == id)


## The folder's asset.json with its id, or {"id": id} when missing or broken.
static func read(id: String) -> Dictionary:
	var stored = JsonFile.read(DIR.path_join(id).path_join("asset.json"))
	var record: Dictionary = stored if stored is Dictionary else {}
	record.id = id
	return record


## Why a record can't be offered: missing fields, another licence, no model. Empty when it can.
static func errors(record: Dictionary) -> Array:
	var found := []
	for field in FIELDS:
		if not (record.get(field) is String and record[field] != ""):
			found.append("%s: no %s" % [record.id, field])
	if record.get("licence") is String and record.licence != "" and not LICENCES.has(record.licence):
		found.append("%s: licence %s is not CC0-1.0 or CC-BY-4.0" % [record.id, record.licence])
	if not ResourceLoader.exists(DIR.path_join(record.id).path_join("bike.glb")):
		found.append("%s: no bike.glb" % record.id)
	return found


## The bike's weight in kg: asset.json's weight_kg when it is a number in 3-30, else DEFAULT_KG (the generic bike too).
static func weight(id: String) -> float:
	return DEFAULT_KG if id == GENERIC else weight_of(read(id))


static func weight_of(record: Dictionary) -> float:
	var kg = record.get("weight_kg")
	return float(kg) if (kg is float or kg is int) and kg >= 3 and kg <= 30 else DEFAULT_KG


## Why a loaded bike can't carry the rider: missing markers or wheels that are not their own nodes.
static func node_errors(bike: Node3D) -> Array:
	var found := []
	for name in MARKERS:
		if bike.get_node_or_null(name) == null:
			found.append("no %s" % name)
	for name in SPINNING:
		var node := bike.get_node_or_null(name)
		if node and node.find_children("*", "MeshInstance3D").is_empty() and not node is MeshInstance3D:
			found.append("%s has no mesh of its own" % name)
	return found


## The bike as a node with every marker as a direct child; unknown or broken ids give the generic bike.
static func load_bike(id: String) -> Node3D:
	var record := read(id) if id != GENERIC else {"id": GENERIC}
	var usable := id != GENERIC and errors(record).is_empty()
	var bike: Node3D = load(DIR.path_join(id).path_join("bike.glb") if usable else GENERIC_PATH).instantiate()
	for key in ["saddle", "bars"]:
		var offset = record.get(key) if usable else null
		if offset is Array and offset.size() == 3 and bike.get_node_or_null(key.capitalize()) == null:
			var marker := Marker3D.new()
			marker.name = key.capitalize()
			marker.position = Vector3(offset[0], offset[1], offset[2])
			bike.add_child(marker)
	if usable and not node_errors(bike).is_empty():
		bike.free()
		return load_bike(GENERIC)
	return bike
