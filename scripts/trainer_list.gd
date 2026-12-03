class_name TrainerList
## The supported trainers list (data/trainers.json): loading, search and status filters.

const PATH := "res://data/trainers.json"
const STATUSES := ["tested", "should_work", "power_only", "not_supported"]
const LABELS := {"tested": "Tested", "should_work": "Should work", "power_only": "Power only", "not_supported": "Not supported"}


## [{brand, model, status, note}], or [] when the file is missing.
static func load_models() -> Array:
	var models = JsonFile.read(PATH)
	return models if models is Array else []


## Models whose brand or model contains search (ignoring case), in status ("" for all), by brand then model.
static func filter(models: Array, search: String, status := "") -> Array:
	var needle := search.strip_edges().to_lower()
	var out := models.filter(func(m): return (status == "" or m.status == status) and (needle == "" or (m.brand + " " + m.model).to_lower().contains(needle)))
	out.sort_custom(func(a, b): return [a.brand.to_lower(), a.model.to_lower()] < [b.brand.to_lower(), b.model.to_lower()])
	return out


## status -> number of models matching search, for the chip labels.
static func counts(models: Array, search: String) -> Dictionary:
	var out := {}
	for status in STATUSES:
		out[status] = filter(models, search, status).size()
	return out
