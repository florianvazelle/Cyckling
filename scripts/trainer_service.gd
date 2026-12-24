class_name TrainerService
extends Node
## The trainer, heart rate strap and ride controller in use, the control mode, virtual gears,
## and the live values pushed to the recorder.

signal devices_changed
signal found_changed
signal message(text: String, kind: String)  # a Notify kind: ok, warn or error
## A ride controller button: shift_up, shift_down, plus or minus.
signal control_pressed(action: String)

enum Mode { ERG, SIMULATION }

const GEARS := 24
const START_GEAR := 12
const WHEEL_M := 2.105  # 700x28c circumference
## What each scan kind must expose, and what to call a device that doesn't.
const WANTED := {"trainer": [BleProtocol.FTMS, BleProtocol.CYCLING_POWER], "hr": [BleProtocol.HEART_RATE],
	"controller": [ZwiftController.SERVICE, ZwiftController.RIDE_SERVICE]}
## A trainer or power meter silent this long counts as having no data.
const QUIET_SECONDS := 3.0
## Seconds between reconnection attempts after a drop; the last one repeats.
const RECONNECT_DELAYS := [2, 4, 8, 16, 30]
const KIND_NAMES := {"trainer": "trainer or power meter", "hr": "heart rate strap", "controller": "ride controller"}
## A search stops by itself after this long.
const SEARCH_SECONDS := 30.0

var devices_path := "user://devices.json"
var settings_path := "user://settings.json"
var backend: BleBackend
var recorder: RideRecorder
var trainer = null  # SimulatedTrainer or BleDevice
var heart_rate: BleDevice
var controller: BleDevice
var found := {}  # id -> {name, kind, rssi, order, connecting}, for backends that list scan results
var remembered := {}  # kind -> {id, name}
var grade_difficulty := 0.5
## The rider plus bike weight the trainer assumes in simulation; 0 = unset (40-150 kg).
var trainer_mass_kg := 0.0
## Steepest grade sent to the trainer (5-20 %).
var max_grade := BleProtocol.MAX_TRAINER_GRADE
## Trainer scans list every named device, not only those advertising FTMS or Cycling Power.
var show_all_devices := false
## A listing scan is running: the devices screen shows the found list even when empty.
var scanning := false
## A search for every kind has run since the screen opened: an empty list then means nothing was found.
var searched := false
var rider_mass_kg := 84.0
## The chosen bike's weight (BikeCatalog.weight), set when a ride loads the rider's look.
var bike_kg := 9.0
var mode := Mode.SIMULATION
var erg_watts := 150
var road_grade := 0.0
var wind := 0.0
## Gears drive the trainer whenever it takes commands and ERG is off; on by default, the Devices switch turns it off.
var virtual_shifting := true
var gear := START_GEAR
var clock := func() -> float: return Time.get_ticks_msec() / 1000.0
var _scan_kind := "trainer"
var _search_until := INF
var _seen := 0  # devices found in this scan, the order's tie-break
var _devices := {}  # id -> BleDevice
var _reconnect := {}  # id -> {kind, name, attempt, next_at} for devices that dropped
var _pedal_since := -1.0
var _last_sent := {}
var _last_send_time := -INF


func _ready() -> void:
	if backend == null:
		backend = platform_backend()
	if backend:
		attach_backend(backend)
	recorder = get_node_or_null("/root/Recorder")
	load_settings()
	_start_connecting.call_deferred()


## Only a real app start: -s test and capture scripts run no main scene and must not touch the rider's devices.
func _start_connecting() -> void:
	if get_tree().current_scene != null:
		connect_remembered()


## Tries every remembered device through the calm reconnection loop, paired in the system or not, with one
## search so the system learns those it hasn't seen yet. The web's chooser needs a click, so it waits for one.
func connect_remembered() -> void:
	if backend == null or backend.picks_device:
		return
	for kind in remembered:
		var id = remembered[kind].get("id")
		if id is String and id != "" and not _devices.has(id):
			_reconnect[id] = {"kind": kind, "name": remembered[kind].get("name", "Bluetooth device"), "attempt": 0,
				"next_at": clock.call(), "startup": true}
	if not _reconnect.is_empty():
		search()


## The Bluetooth backend for this platform, or null when there is none yet.
static func platform_backend() -> BleBackend:
	if OS.has_feature("web"):
		return WebBleBackend.new()
	if OS.has_feature("android"):
		return AndroidBleBackend.new() if AndroidBleBackend.plugin_loaded() else null
	if NativeBleBackend.library_loaded():
		return NativeBleBackend.new()
	return null


func attach_backend(b: BleBackend) -> void:
	backend = b
	if not b.is_inside_tree():
		add_child(b)
	b.device_found.connect(_on_found)
	b.connected.connect(_on_connected)
	b.disconnected.connect(_on_disconnected)
	b.notified.connect(_on_notified)
	b.failed.connect(_on_failed)
	b.availability_changed.connect(devices_changed.emit)


func bluetooth_available() -> bool:
	return backend != null and backend.is_available()


func load_settings() -> void:
	grade_difficulty = 0.5  # defaults first: a profile switch reloads from a file that may not exist yet
	virtual_shifting = true
	trainer_mass_kg = 0.0
	max_grade = BleProtocol.MAX_TRAINER_GRADE
	show_all_devices = false
	var settings = JsonFile.read(settings_path)
	if settings is Dictionary and (settings.get("grade_difficulty") is float):
		grade_difficulty = clampf(settings.grade_difficulty, 0.0, 1.0)
	# "gears", not the old "virtual_shifting": older builds saved false there by default.
	if settings is Dictionary and (settings.get("gears") is bool):
		virtual_shifting = settings.gears
	if settings is Dictionary and (settings.get("trainer_mass_kg") is float):
		trainer_mass_kg = _trainer_mass(settings.trainer_mass_kg)
	if settings is Dictionary and (settings.get("max_grade") is float):
		max_grade = clampf(settings.max_grade, 5.0, BleProtocol.MAX_TRAINER_GRADE)
	if settings is Dictionary and (settings.get("show_all_devices") is bool):
		show_all_devices = settings.show_all_devices
	var devices = JsonFile.read(devices_path)
	remembered = devices if devices is Dictionary else {}


func set_grade_difficulty(value: float) -> void:
	grade_difficulty = clampf(value, 0.0, 1.0)
	_save_settings()


func set_virtual_shifting(on: bool) -> void:
	virtual_shifting = on
	_save_settings()


## Below 40 kg means unset (the slider's "Off" step).
func set_trainer_mass(kg: float) -> void:
	trainer_mass_kg = _trainer_mass(kg)
	_save_settings()


static func _trainer_mass(kg: float) -> float:
	return 0.0 if kg < 40.0 else minf(kg, 150.0)


func set_max_grade(value: float) -> void:
	max_grade = clampf(value, 5.0, BleProtocol.MAX_TRAINER_GRADE)
	_save_settings()


func set_show_all_devices(on: bool) -> void:
	show_all_devices = on
	_save_settings()


func _save_settings() -> void:
	JsonFile.write(settings_path, {"grade_difficulty": grade_difficulty, "gears": virtual_shifting,
		"trainer_mass_kg": trainer_mass_kg, "max_grade": max_grade, "show_all_devices": show_all_devices})
	_apply_mode(true)


## Virtual gears drive the trainer: switch on, ERG off (simulation) and a connected controllable trainer.
func gears_active() -> bool:
	return gears_off_reason() == ""


## A trainer that takes commands is connected: the hardware virtual shifting needs (a Zwift Cog can't be detected).
func controllable() -> bool:
	return trainer != null and trainer.controllable and trainer.state == "connected"


## Why gears are not in use, for the debug view; "" while they are.
func gears_off_reason() -> String:
	if not controllable():
		return "no controllable trainer"
	if mode == Mode.ERG:
		return "ERG on"
	if not virtual_shifting:
		return "switch off"
	return ""


func shift(direction: int) -> void:
	gear = clampi(gear + direction, 1, GEARS)
	_apply_mode(true)


## Ratio of virtual gear g (1..24): 0.75 to 5.49 in even percentage steps.
static func gear_ratio(g: int) -> float:
	return 0.75 * pow(5.49 / 0.75, (g - 1) / float(GEARS - 1))


## ERG target that feels like gear g: the power the road needs at the speed this cadence gives in that gear.
static func gear_watts(g: int, cadence: float, mass_kg: float, grade_pct: float) -> int:
	var speed := cadence / 60.0 * gear_ratio(g) * WHEEL_M
	return maxi(roundi(RidePhysics.resistance_power(speed, mass_kg, grade_pct)), 0)


func use_simulated() -> void:
	_drop(trainer)
	_cancel_retries("trainer")
	var sim := SimulatedTrainer.new()
	add_child(sim)
	trainer = sim
	_apply_mode(true)
	devices_changed.emit()


## Scans for one slot (Reconnect) or "any" (Search); a remembered device of that slot connects by itself.
func scan(kind: String) -> void:
	_scan_kind = kind
	found.clear()
	_seen = 0
	scanning = not backend.picks_device
	backend.scan(kind, show_all_devices and kind in ["trainer", "any"])
	found_changed.emit()


## Looks for every kind at once for SEARCH_SECONDS; the rider picks from the list.
func search() -> void:
	searched = true
	_search_until = clock.call() + SEARCH_SECONDS
	scan("any")


func stop_search() -> void:
	backend.stop_scan()
	scanning = false
	found_changed.emit()


func connect_found(id: String) -> void:
	backend.stop_scan()
	scanning = false
	if found.has(id):
		found[id].connecting = true
	backend.connect_device(id)
	found_changed.emit()


## The slot a device's services fit: trainer first, so a trainer that also sends heart rate stays a trainer.
static func kind_for(services: PackedStringArray) -> String:
	for kind in ["trainer", "hr", "controller"]:
		if WANTED[kind].any(func(s): return s in services):
			return kind
	return "unknown"


## Signal bars (1-4) for a signal in dBm; 0 means unknown and hides them.
static func signal_bars(rssi: int) -> int:
	if rssi == 0:
		return 0
	return 4 if rssi >= -60 else 3 if rssi >= -70 else 2 if rssi >= -80 else 1


## Found ids, remembered devices first, then strongest signal; a row never moves once listed.
func found_ids() -> Array:
	var ids := found.keys()
	ids.sort_custom(func(a, b): return found[a].order < found[b].order)
	return ids


func disconnect_kind(kind: String) -> void:
	scanning = false
	found_changed.emit()
	_cancel_retries(kind)
	if kind == "hr":
		_drop(heart_rate)
		heart_rate = null
	elif kind == "controller":
		_drop(controller)
		controller = null
	else:
		_drop(trainer)
		trainer = null
	devices_changed.emit()


func set_mode(value: Mode) -> void:
	mode = value
	_apply_mode(true)


func set_erg(watts: int) -> void:
	erg_watts = clampi(watts, 0, 2000)
	_apply_mode(true)


func set_road_grade(grade_pct: float, wind_mps := 0.0) -> void:
	road_grade = grade_pct
	wind = wind_mps
	_apply_mode(false)


## True when the trainer or power meter has sent data before but is now disconnected or silent.
func is_quiet() -> bool:
	return trainer is BleDevice and trainer.last_data_at >= 0.0 \
		and (trainer.state != "connected" or clock.call() - trainer.last_data_at >= QUIET_SECONDS)


## Latest values from the trainer and the strap; speed falls back to the flat-road model.
func live_values() -> Dictionary:
	var t: Dictionary = trainer.values if trainer and trainer.state == "connected" and not is_quiet() else {}
	var v := {"power": t.get("power"), "cadence": t.get("cadence"), "speed": t.get("speed"), "hr": t.get("hr")}
	if heart_rate and heart_rate.state == "connected":
		v.hr = heart_rate.values.get("hr")
	if v.power != null and v.speed == null:
		v.speed = RidePhysics.steady_speed(maxf(v.power, 0.0), rider_mass_kg)
	return v


func _process(_delta: float) -> void:
	var profile := get_node_or_null("/root/Profile") if is_inside_tree() else null
	if profile:
		rider_mass_kg = profile.data.weight_kg + bike_kg
	if trainer is BleDevice:
		trainer.tick(clock.call())
	_apply_mode(false)
	_retry_dropped()
	if scanning and _scan_kind == "any" and clock.call() >= _search_until:
		stop_search()
	if recorder and trainer:
		recorder.set_values(live_values())


## One connection attempt at a time per dropped device, waiting longer after each failure.
func _retry_dropped() -> void:
	var now: float = clock.call()
	for id in _reconnect:
		var r: Dictionary = _reconnect[id]
		if now >= r.next_at:
			backend.connect_device(id)
			r.attempt += 1
			r.next_at = now + RECONNECT_DELAYS[mini(r.attempt, RECONNECT_DELAYS.size() - 1)]


func _on_notified(id: String, characteristic: String, bytes: PackedByteArray) -> void:
	if _devices.has(id):
		_devices[id].last_data_at = clock.call()
		_devices[id].on_notified(characteristic, bytes)


func _on_found(id: String, device_name: String, rssi := 0, services := PackedStringArray()) -> void:
	if _devices.has(id) or found.has(id):
		return
	var known := remembered.values().any(func(r): return r.get("id") == id)
	# Rank fixed on first sight (rssi 0 is unknown, ranked weakest), then arrival order.
	var rank := (0 if known else 1000) + (-rssi if rssi < 0 else 200)
	_seen += 1
	found[id] = {"name": device_name, "kind": kind_for(services), "rssi": rssi, "order": rank * 1000 + _seen, "connecting": false}
	if backend.picks_device or remembered.get(_scan_kind, {}).get("id") == id:
		connect_found(id)
	else:
		found_changed.emit()


func _on_connected(id: String, services: PackedStringArray) -> void:
	var again: Dictionary = _reconnect.get(id, {})
	_reconnect.erase(id)
	var kind: String = again.get("kind", _scan_kind)
	var device_name: String = again.get("name", found.get(id, {}).get("name", "Bluetooth device"))
	if found.has(id):
		found.erase(id)
		found_changed.emit()
	if kind == "any":
		kind = kind_for(services)
		if kind == "unknown":
			message.emit(tr("%s is not a trainer, heart rate strap or controller.") % tr(device_name), "error")
			backend.disconnect_device(id)
			return
		var old = heart_rate if kind == "hr" else controller if kind == "controller" else trainer
		if old != null and not (old is BleDevice and old.id == id):
			disconnect_kind(kind)  # the picked device replaces the slot's old one
	elif not WANTED[kind].any(func(s): return s in services):
		message.emit(tr("%s is not a %s.") % [tr(device_name), tr(KIND_NAMES[kind])], "error")
		backend.disconnect_device(id)
		return
	var device: BleDevice
	if kind == "controller":
		var zwift := ZwiftController.new(backend, id, device_name, services)
		zwift.pressed.connect(control_pressed.emit)
		device = zwift
	else:
		device = BleDevice.new(backend, id, device_name, services)
	device.failed.connect(func(text): message.emit(text, "error"))
	device.message.connect(func(text): message.emit(text, "ok"))  # only good news: ERG is back
	device.calibration_changed.connect(func(_text): if not device.calibrating: _apply_mode(true))  # resume the mode
	match kind:  # drops the old device first: on a reconnection it has the same id
		"hr":
			_drop(heart_rate)
			heart_rate = device
		"controller":
			_drop(controller)
			controller = device
		_:
			_drop(trainer)
			trainer = device
	_devices[id] = device
	_cancel_retries(kind)  # a late start-up attempt must not replace the device now in the slot
	remembered[kind] = {"id": id, "name": device_name}
	JsonFile.write(devices_path, remembered)
	_apply_mode(true)
	if again and not again.get("startup", false):
		message.emit(tr("%s reconnected.") % tr(device_name), "ok")
	devices_changed.emit()


func _on_failed(id: String, text: String) -> void:
	if found.has(id) and found[id].connecting:
		found[id].connecting = false
		found_changed.emit()
	if not _reconnect.has(id):  # retries fail quietly
		message.emit(text, "error")


func _on_disconnected(id: String) -> void:
	var device: BleDevice = _devices.get(id)
	if device == null or device.state == "disconnected":
		return
	device.on_disconnected()
	var kind := "hr" if device == heart_rate else "controller" if device == controller else "trainer"
	_reconnect[id] = {"kind": kind, "name": device.display_name, "attempt": 0, "next_at": clock.call() + RECONNECT_DELAYS[0]}
	message.emit(tr("%s disconnected.") % tr(device.display_name), "warn")
	devices_changed.emit()


func _cancel_retries(kind: String) -> void:
	for id in _reconnect.keys():
		if _reconnect[id].kind == kind:
			_reconnect.erase(id)


func _drop(device) -> void:
	if device is SimulatedTrainer:
		device.queue_free()
	elif device is BleDevice:
		_devices.erase(device.id)
		_reconnect.erase(device.id)
		if device.state == "connected":
			device.state = "disconnected"
			backend.disconnect_device(device.id)


func _apply_mode(force: bool) -> void:
	if trainer == null or not trainer.controllable or trainer.state != "connected" \
			or (trainer is BleDevice and trainer.calibrating):
		return
	match mode:
		Mode.ERG:
			var cadence = trainer.values.get("cadence")
			if cadence == null or cadence < 20:
				_pedal_since = -1.0
			elif _pedal_since < 0.0:
				_pedal_since = clock.call()
			var factor := BleProtocol.erg_ramp_factor(clock.call() - _pedal_since) if _pedal_since >= 0.0 else 0.5
			_send("erg", roundi(erg_watts * factor), force)
		Mode.SIMULATION:
			var mass_ratio := rider_mass_kg / trainer_mass_kg if trainer_mass_kg > 0.0 else 1.0
			var grade := snappedf(BleProtocol.trainer_grade(road_grade, grade_difficulty, max_grade, mass_ratio), 0.01)
			var cadence = trainer.values.get("cadence")
			if virtual_shifting and cadence != null:
				_send("erg", gear_watts(gear, cadence, rider_mass_kg, grade), force)
			else:
				_send("sim", grade, force)


## Sends a changed target at most every 0.5 s so the trainer is not flooded.
func _send(kind: String, value: Variant, force: bool) -> void:
	var now: float = clock.call()
	if not force and (_last_sent.get(kind) == value or now - _last_send_time < 0.5):
		return
	_last_sent = {kind: value}
	_last_send_time = now
	match kind:
		"erg": trainer.set_erg(value)
		"sim": trainer.set_simulation(value, wind)
