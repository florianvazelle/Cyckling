extends Control
## Which trainer models work with the app: search, one-status chips with counts, models by brand, a note per model.

var _models := TrainerList.load_models()
var _search: LineEdit
var _chips := {}  # status -> chip
var _status := ""
var _open := {}  # "brand model" -> true for rows showing their note
var _list: VBoxContainer


func _ready() -> void:
	var box := UI.screen(self, "Supported trainers")
	_search = LineEdit.new()
	_search.placeholder_text = "Search by brand or model"
	_search.custom_minimum_size.y = UI.MIN_TOUCH
	_search.text_changed.connect(func(_t): _refresh())
	box.add_child(_search)
	var chips := HFlowContainer.new()  # wraps on narrow windows
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	box.add_child(chips)
	for status in TrainerList.STATUSES:
		_chips[status] = UI.chip(chips, "", false, func(on): _pick(status if on else ""))
	_list = UI.scroll(box, 6)
	UI.footer(box, UI.go.bind(get_tree(), "devices_screen"))
	_refresh()


## Chips act as one choice; picking the chosen one again shows all.
func _pick(status: String) -> void:
	_status = status
	for s in _chips:
		_chips[s].set_pressed_no_signal(s == status)
	_refresh()


func _refresh() -> void:
	var counts := TrainerList.counts(_models, _search.text)
	for s in _chips:
		_chips[s].text = "%s (%d)" % [tr(TrainerList.LABELS[s]), counts[s]]
	for child in _list.get_children():
		child.queue_free()
	var shown := TrainerList.filter(_models, _search.text, _status)
	if shown.is_empty():
		UI.label(_list, "No trainer matches. If yours has Bluetooth FTMS, it should work.", "MutedLabel").autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var brand := ""
	for m in shown:
		if m.brand != brand:
			brand = m.brand
			UI.section(_list, brand)
		var key: String = m.brand + " " + m.model
		var row := UI.list_row(_list, m.model, tr(TrainerList.LABELS[m.status]), func():
			_open[key] = not _open.get(key, false)
			_refresh(), _open.get(key, false))
		var colour: Color = {"tested": UI.C.ok, "not_supported": UI.C.error}.get(m.status, UI.C.muted)
		if not _open.get(key, false):
			row.get_child(0).get_child(1).add_theme_color_override("font_color", colour)
		if _open.get(key, false):
			var note := UI.label(_list, tr(m.note), "MutedLabel")
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
