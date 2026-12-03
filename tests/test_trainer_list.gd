extends RefCounted

const MODELS := [
	{"brand": "Wahoo", "model": "KICKR CORE", "status": "should_work", "note": ""},
	{"brand": "Wahoo", "model": "KICKR", "status": "tested", "note": ""},
	{"brand": "Favero", "model": "Assioma Duo", "status": "power_only", "note": ""},
	{"brand": "Saris", "model": "M2", "status": "power_only", "note": ""},
	{"brand": "Saris", "model": "Fluid2", "status": "not_supported", "note": ""},
]


func test_data_file(t) -> void:
	var models := TrainerList.load_models()
	t.check(models.size() > 20, "the list ships with the app, got %d" % models.size())
	for m in models:
		t.check(m.get("status") in TrainerList.STATUSES and m.get("brand") is String and m.get("model") is String
			and m.get("note") is String and m.note != "", "valid entry: %s" % [m])
	t.check(TrainerList.counts(models, "").tested == 0, "nothing marked Tested without confirmation on real hardware")


func test_search_and_order(t) -> void:
	var names := TrainerList.filter(MODELS, "kickr").map(func(m): return m.model)
	t.check(names == ["KICKR", "KICKR CORE"], "case-insensitive search, sorted, got %s" % [names])
	var brands := TrainerList.filter(MODELS, "").map(func(m): return m.brand)
	t.check(brands == ["Favero", "Saris", "Saris", "Wahoo", "Wahoo"], "by brand, got %s" % [brands])
	t.check(TrainerList.filter(MODELS, "SARIS fluid").size() == 1, "brand and model together")


func test_counts_and_status(t) -> void:
	t.check(TrainerList.counts(MODELS, "") == {"tested": 1, "should_work": 1, "power_only": 2, "not_supported": 1}, "all counts")
	t.check(TrainerList.counts(MODELS, "saris") == {"tested": 0, "should_work": 0, "power_only": 1, "not_supported": 1}, "counts follow the search")
	t.check(TrainerList.filter(MODELS, "", "power_only").size() == 2, "status filter")
	t.check(TrainerList.filter(MODELS, "zzz").is_empty() and TrainerList.filter(MODELS, "kickr", "power_only").is_empty(), "empty results")
