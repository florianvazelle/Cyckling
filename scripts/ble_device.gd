class_name BleDevice
extends RefCounted
## A paired Bluetooth device decoded with BleProtocol. Control commands wait until the trainer grants control.

signal state_changed
signal failed(message: String)
signal message(text: String)
## Spin-down progress for the devices screen; calibrating is false once it ended.
signal calibration_changed(text: String)

## Readings above this (or below 0: 65 000 W arrives as a negative sint16) are glitches; the previous power is kept.
const MAX_POWER_W := 3000
## Seconds between control requests while another app holds the trainer.
const HELD_RETRY_SECONDS := 10.0
const HELD_TEXT := "Another app holds the trainer. You ride on its power; ERG comes back when it lets go."

var id: String
var display_name: String
var services: PackedStringArray
var controllable: bool
var state := "connected"
var values := {}
## Clock time of the last notification, -1 before the first; the service stamps it.
var last_data_at := -1.0
var calibrating := false
var calibration := ""
var _backend: BleBackend
var _control := "none"  # none, requested, granted, held (by another app)
var _held_at := -1.0  # clock time of the last control request while held; -1 until the next tick
var _pending := PackedByteArray()
var _last_crank := {}


func _init(backend: BleBackend, device_id: String, device_name: String, device_services: PackedStringArray) -> void:
	_backend = backend
	id = device_id
	display_name = device_name
	services = device_services
	controllable = BleProtocol.FTMS in services
	if controllable:
		_backend.subscribe(id, BleProtocol.FTMS, BleProtocol.INDOOR_BIKE_DATA)
		_backend.subscribe(id, BleProtocol.FTMS, BleProtocol.CONTROL_POINT)
		_backend.subscribe(id, BleProtocol.FTMS, BleProtocol.FITNESS_MACHINE_STATUS)
		_control = "requested"
		_write(BleProtocol.request_control())
	elif BleProtocol.CYCLING_POWER in services:
		_backend.subscribe(id, BleProtocol.CYCLING_POWER, BleProtocol.POWER_MEASUREMENT)
	if BleProtocol.HEART_RATE in services:
		_backend.subscribe(id, BleProtocol.HEART_RATE, BleProtocol.HR_MEASUREMENT)


func kind_label() -> String:
	if BleProtocol.FTMS in services:
		return "controllable trainer"
	if BleProtocol.CYCLING_POWER in services:
		return "power only"
	return "heart rate"


func on_notified(characteristic: String, bytes: PackedByteArray) -> void:
	var power = values.get("power")
	_decode(characteristic, bytes)
	if values.get("power") != null and (values.power > MAX_POWER_W or values.power < 0):
		values.power = power


func _decode(characteristic: String, bytes: PackedByteArray) -> void:
	match characteristic:
		BleProtocol.INDOOR_BIKE_DATA:
			values.merge(BleProtocol.parse_indoor_bike_data(bytes), true)
		BleProtocol.POWER_MEASUREMENT:
			var m := BleProtocol.parse_power_measurement(bytes)
			if m.is_empty():
				return
			values.power = m.power
			var cadence = BleProtocol.crank_cadence(_last_crank, m)
			if cadence != null:
				values.cadence = cadence
			if m.has("crank_revs"):
				_last_crank = m
		BleProtocol.HR_MEASUREMENT:
			values.hr = BleProtocol.parse_heart_rate(bytes)
		BleProtocol.CONTROL_POINT:
			_on_response(BleProtocol.parse_control_response(bytes))
		BleProtocol.FITNESS_MACHINE_STATUS:
			_on_status(BleProtocol.parse_machine_status(bytes))


func on_disconnected() -> void:
	state = "disconnected"
	values = {}
	state_changed.emit()


func set_erg(watts: int) -> void:
	_command(BleProtocol.target_power(watts))


func set_level(percent: int) -> void:
	_command(BleProtocol.resistance_level(percent))


func set_simulation(grade_pct: float, wind_mps: float) -> void:
	_command(BleProtocol.simulation(grade_pct, wind_mps))


func is_held() -> bool:
	return _control == "held"


## Asks for a spin-down; progress arrives through calibration_changed.
func calibrate() -> void:
	calibrating = true
	_set_calibration("")
	_command(BleProtocol.spin_down())


## Called every frame with the service clock: asks for control again while another app holds the trainer.
func tick(now: float) -> void:
	if _control != "held":
		return
	if _held_at < 0.0:
		_held_at = now
	elif now - _held_at >= HELD_RETRY_SECONDS:
		_held_at = now
		_write(BleProtocol.request_control())


func _command(bytes: PackedByteArray) -> void:
	if not controllable:
		return
	if _control == "granted":
		_write(bytes)
	else:
		_pending = bytes  # only the latest command matters once control arrives


func _on_response(response: Dictionary) -> void:
	if response.is_empty():
		return
	if response.op == BleProtocol.OP_SPIN_DOWN:
		if response.success and response.params.size() >= 4:
			_set_calibration(tr("Speed up to %d–%d km/h") % [response.params.decode_u16(0) / 100.0, response.params.decode_u16(2) / 100.0])
		elif response.result == BleProtocol.RESULT_NOT_SUPPORTED:
			_end_calibration(tr("This trainer can't be calibrated from the app. Use its maker's app."))
		elif not response.success:
			_end_calibration(tr("Calibration failed. Try again."))
		return
	if not response.success:
		if response.op == BleProtocol.OP_REQUEST_CONTROL:
			_hold()
		else:
			failed.emit(tr("%s rejected a command (op 0x%02x).") % [display_name, response.op])
		return
	if response.op == BleProtocol.OP_REQUEST_CONTROL:
		if _control == "held":
			message.emit(tr("ERG is back: %s is yours again.") % display_name)
		_control = "granted"
		state_changed.emit()
		_write(BleProtocol.start())
		if not _pending.is_empty():
			_write(_pending)
			_pending = PackedByteArray()


func _on_status(status: Dictionary) -> void:
	match status.get("op"):
		BleProtocol.STATUS_CONTROL_LOST:
			_hold()
		BleProtocol.STATUS_SPIN_DOWN:
			match status.value:
				2: _end_calibration(tr("Calibration done"))
				3: _end_calibration(tr("Calibration failed. Try again."))
				4: _set_calibration(tr("Stop pedalling"))


## Another app holds control: live data keeps flowing, the latest command waits in _pending.
func _hold() -> void:
	if _control == "held":
		_held_at = -1.0
		return  # a refused retry: the user already knows
	_control = "held"
	_held_at = -1.0
	failed.emit(tr(HELD_TEXT))
	state_changed.emit()


func _set_calibration(text: String) -> void:
	calibration = text
	calibration_changed.emit(text)


func _end_calibration(text: String) -> void:
	calibrating = false
	_set_calibration(text)


func _write(bytes: PackedByteArray) -> void:
	_backend.write(id, BleProtocol.FTMS, BleProtocol.CONTROL_POINT, bytes)
