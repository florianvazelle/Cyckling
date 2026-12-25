class_name ZwiftController
extends BleDevice
## A Zwift Click, Click v2, Ride or Play controller, following BikeControl's implementation
## (see openspec zwift-cog-compatibility design). Reports each newly pressed button as
## shift_up, shift_down, plus or minus; other buttons are ignored.

signal pressed(action: String)

const SERVICE := "0001"  # Click v1, Play: 00000001-19CA-4651-86E5-FA29DCDD09D1
const RIDE_SERVICE := "fc82"  # Ride, Click v2
const ASYNC := "0002"  # button notifications
const SYNC_RX := "0003"  # commands
const SYNC_TX := "0004"  # command answers
const RIDE_ON := [0x52, 0x69, 0x64, 0x65, 0x4F, 0x6E]  # "RideOn"
const CLICK_V2_ANSWER := [0x02, 0x03]  # after "RideOn"
const CLICK_V2_START := [0xFF, 0x04, 0x00]
const CLICK := 0x37
const PLAY := 0x07
const RIDE := 0x23
## Ride button bits (a press clears its bit) and their actions.
const RIDE_BUTTONS := {0x2: "plus", 0x8: "minus", 0x20: "minus", 0x40: "plus",
	0x100: "shift_up", 0x200: "shift_down", 0x1000: "shift_up", 0x2000: "shift_down"}

var _service := SERVICE
var _held := []


func _init(backend: BleBackend, device_id: String, device_name: String, device_services: PackedStringArray) -> void:
	super(backend, device_id, device_name, device_services)
	if RIDE_SERVICE in services:
		_service = RIDE_SERVICE
	_backend.subscribe(id, _service, ASYNC)
	_backend.subscribe(id, _service, SYNC_TX)
	_backend.write(id, _service, SYNC_RX, PackedByteArray(RIDE_ON))
	print("[click-debug] %s connected, service %s, services %s" % [id.right(5), _service, services])  # TEMP


func kind_label() -> String:
	return "ride controller"


func on_notified(_characteristic: String, bytes: PackedByteArray) -> void:
	print("[click-debug] %s %s %s -> %s" % [id.right(5), _characteristic, bytes.hex_encode(), actions(bytes)])  # TEMP: remove after the Click diagnosis
	if bytes.slice(0, 8) == PackedByteArray(RIDE_ON + CLICK_V2_ANSWER):
		_backend.write(id, _service, SYNC_RX, PackedByteArray(CLICK_V2_START))
		return
	var now = actions(bytes)
	if now == null:
		return  # battery, idle or handshake messages
	for action in now:
		if not action in _held:
			pressed.emit(action)
	_held = now


## Actions of the buttons held in a button notification, or null for other messages.
static func actions(b: PackedByteArray) -> Variant:
	if b.is_empty() or not b[0] in [CLICK, PLAY, RIDE]:
		return null
	var f := varints(b.slice(1))
	var out := []
	match b[0]:
		CLICK:  # field 1 is +, field 2 is −; 0 means pressed
			if f.get(1, 1) == 0:
				out.append("shift_up")
			if f.get(2, 1) == 0:
				out.append("shift_down")
		PLAY:  # field 1 is 0 on the right side; 2 Y/up, 5 B/down, 6 shoulder; 0 means pressed
			if f.get(2, 1) == 0:
				out.append("plus")
			if f.get(5, 1) == 0:
				out.append("minus")
			if f.get(6, 1) == 0:
				out.append("shift_up" if f.get(1, 1) == 0 else "shift_down")
		RIDE:
			var buttons: int = f.get(1, 0xFFFFFFFF)
			for bit in RIDE_BUTTONS:
				if buttons & bit == 0 and not RIDE_BUTTONS[bit] in out:
					out.append(RIDE_BUTTONS[bit])
	return out


## Varint fields of a protobuf message by field number; other wire types are skipped.
static func varints(b: PackedByteArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < b.size():
		var key := _varint(b, i)
		i = key[1]
		match key[0] & 7:
			0:
				var value := _varint(b, i)
				out[key[0] >> 3] = value[0]
				i = value[1]
			1: i += 8
			2:
				var length := _varint(b, i)
				i = length[1] + length[0]
			5: i += 4
			_: break
	return out


## [value, index after it]; a truncated varint ends past the buffer.
static func _varint(b: PackedByteArray, i: int) -> Array:
	var value := 0
	var shift := 0
	while i < b.size():
		value |= (b[i] & 0x7F) << shift
		i += 1
		if b[i - 1] < 0x80:
			return [value, i]
		shift += 7
	return [value, b.size() + 1]
