class_name NativeBleBackend
extends BleBackend
## Desktop Bluetooth through the NativeBle GDExtension (native/ble, btleplug). Polls its events every frame.

var _native: RefCounted  # NativeBle; typed loosely because the class only exists when the library loaded
var _unavailable_reason := ""


static func library_loaded() -> bool:
	return ClassDB.class_exists("NativeBle")


func _init() -> void:
	picks_device = false
	if library_loaded():
		_native = ClassDB.instantiate("NativeBle")


func is_available() -> bool:
	return _native != null and _native.is_available()


func unavailable_reason() -> String:
	return _unavailable_reason


func scan(kind: String, all := false) -> void:
	_native.scan(kind, all)


func stop_scan() -> void:
	_native.stop_scan()


func connect_device(id: String) -> void:
	_native.connect_device(id)


func subscribe(id: String, _service: String, characteristic: String) -> void:
	_native.subscribe(id, characteristic)


func write(id: String, _service: String, characteristic: String, bytes: PackedByteArray) -> void:
	_native.write(id, characteristic, bytes)


func disconnect_device(id: String) -> void:
	_native.disconnect_device(id)


func _process(_delta: float) -> void:
	if _native:
		for event in _native.poll():
			handle_event(event)


## [kind, id, text, bytes] from the native worker.
func handle_event(event: Array) -> void:
	var id: String = event[1]
	match event[0]:
		"available":
			availability_changed.emit()
		"unavailable":
			_unavailable_reason = event[2]
			availability_changed.emit()
		"found": emit_found(id, event[2])
		"connected": connected.emit(id, PackedStringArray(String(event[2]).split(",", false)))
		"notified": notified.emit(id, event[2], event[3])
		"disconnected": disconnected.emit(id)
		"failed": failed.emit(id, "Bluetooth: " + String(event[2]))
