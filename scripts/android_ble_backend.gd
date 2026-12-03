class_name AndroidBleBackend
extends BleBackend
## Android Bluetooth through the CycklingBle plugin (native/android-ble). Asks for permissions before the first scan.

const PERMISSION_REASON := "Bluetooth permission was not granted."

var _plugin: Object  # the CycklingBle singleton; a stand-in in tests
var _pending_scan := ""
var _pending_all := false
var _refused := false


static func plugin_loaded() -> bool:
	return Engine.has_singleton("CycklingBle")


func _init() -> void:
	picks_device = false
	if plugin_loaded():
		_plugin = Engine.get_singleton("CycklingBle")


func _ready() -> void:
	get_tree().on_request_permissions_result.connect(func(_permission, granted): on_permission_result(granted))


## Usable when the adapter is on; a missing permission is asked for on scan, unless it was refused.
func is_available() -> bool:
	var reason := unavailable_reason()
	return reason == "" or (reason == PERMISSION_REASON and not _refused)


func unavailable_reason() -> String:
	if _plugin == null:
		return "The Bluetooth plugin is missing from this build."
	if _refused:
		return "Bluetooth can't be used without the nearby devices permission. Allow it in the system settings."
	return _plugin.unavailableReason()


func scan(kind: String, all := false) -> void:
	if _plugin.unavailableReason() == PERMISSION_REASON:
		_pending_scan = kind
		_pending_all = all
		OS.request_permissions()
		return
	_plugin.scan(kind, all)


func on_permission_result(granted: bool) -> void:
	_refused = not granted and _plugin.unavailableReason() == PERMISSION_REASON
	availability_changed.emit()
	if _refused:
		failed.emit("", unavailable_reason())
	elif _pending_scan != "" and _plugin.unavailableReason() == "":
		_plugin.scan(_pending_scan, _pending_all)
	_pending_scan = ""


func stop_scan() -> void:
	_plugin.stopScan()


func connect_device(id: String) -> void:
	_plugin.connectDevice(id)


func subscribe(id: String, _service: String, characteristic: String) -> void:
	_plugin.subscribe(id, characteristic)


func write(id: String, _service: String, characteristic: String, bytes: PackedByteArray) -> void:
	_plugin.write(id, characteristic, bytes)


func disconnect_device(id: String) -> void:
	_plugin.disconnectDevice(id)


func _process(_delta: float) -> void:
	if _plugin:
		for line in _plugin.poll():
			handle_event(line)


## "type|id|hex|text"; the text comes last so device names may contain "|".
func handle_event(line: String) -> void:
	var parts := line.split("|", true, 3)
	if parts.size() < 4:
		return
	var id := parts[1]
	match parts[0]:
		"found": emit_found(id, parts[3])
		"connected": connected.emit(id, PackedStringArray(parts[3].split(",", false)))
		"notified": notified.emit(id, parts[3], parts[2].hex_decode())
		"disconnected": disconnected.emit(id)
		"failed": failed.emit(id, "Bluetooth: " + parts[3])
