class_name BleBackend
extends Node
## Raw Bluetooth LE byte pipe, implemented once per platform. Decoding lives in BleDevice and BleProtocol.

## rssi is the signal in dBm (0 when unknown); services are the advertised short ids the app uses.
signal device_found(id: String, name: String, rssi: int, services: PackedStringArray)
signal connected(id: String, services: PackedStringArray)
signal disconnected(id: String)
signal notified(id: String, characteristic: String, bytes: PackedByteArray)
signal failed(id: String, message: String)
## The platform finished checking (or lost) its Bluetooth adapter.
signal availability_changed

## True when the platform picks one device itself (the Web Bluetooth chooser) instead of listing scan results.
var picks_device := false


## Emits device_found from "<rssi>|<services>|<name>" (native and Android); the name may contain "|".
func emit_found(id: String, text: String) -> void:
	var parts := text.split("|", true, 2)
	if parts.size() < 3:
		device_found.emit(id, text, 0, PackedStringArray())
	else:
		device_found.emit(id, parts[2], parts[0].to_int(), PackedStringArray(parts[1].split(",", false)))


func is_available() -> bool:
	return false


## kind is "trainer", "hr", "controller" or "any" (every service the app uses); all lists every named device instead of filtering on services.
func scan(_kind: String, _all := false) -> void:
	pass


func stop_scan() -> void:
	pass


func connect_device(_id: String) -> void:
	pass


func subscribe(_id: String, _service: String, _characteristic: String) -> void:
	pass


func write(_id: String, _service: String, _characteristic: String, _bytes: PackedByteArray) -> void:
	pass


func disconnect_device(_id: String) -> void:
	pass
