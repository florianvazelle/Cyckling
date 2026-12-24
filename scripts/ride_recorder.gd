class_name RideRecorder
extends Node
## Records one sample per second from the latest values pushed by any data source.
## The ride in progress is appended to current.jsonl so it can be recovered after a crash.

signal state_changed
## Emitted after each recorded sample (never while paused).
signal ticked

enum State { IDLE, RECORDING, PAUSED }

const INPUTS := ["power", "cadence", "speed", "hr", "lat", "lon", "alt"]
const FLUSH_EVERY := 10
## Seconds without power or cadence before a ride pauses by itself.
const AUTO_PAUSE_SECONDS := 3

var current_path := "user://rides/current.jsonl"
var state := State.IDLE
var ride := {}
var latest := {}
## True when the ride paused itself; pedalling resumes it. A pause by the user clears it.
var auto_paused := false
var _still := 0
var _unflushed := PackedStringArray()
var _timer: Timer


func _ready() -> void:
	state_changed.connect(func(): DisplayServer.screen_set_keep_on(wants_screen_on()))
	_timer = Timer.new()
	_timer.timeout.connect(tick)
	add_child(_timer)


## Called by data sources whenever they have new values; missing keys keep their last value.
func set_values(values: Dictionary) -> void:
	latest.merge(values, true)


func start(ftp: int) -> void:
	ride = new_ride(int(Time.get_unix_time_from_system()), ftp)
	latest = {}
	auto_paused = false
	_still = 0
	_log({"start": ride.start, "ftp": ftp})
	_flush(true)
	state = State.RECORDING
	if _timer:
		_timer.start(1.0)
	state_changed.emit()


## One second of ride time. The timer calls it; tests call it directly.
func tick() -> void:
	if state == State.IDLE:
		return
	var pedalling := is_pedalling(latest)
	if state == State.PAUSED and auto_paused and pedalling:
		resume()
	if state == State.RECORDING:
		var sample := {"t": ride.elapsed}
		for key in INPUTS:
			sample[key] = latest.get(key)
		append_sample(ride, sample)
		_log(sample)
		if _unflushed.size() >= FLUSH_EVERY:
			_flush()
		ride.elapsed += 1
		ticked.emit()
		_still = 0 if pedalling else _still + 1
		if _still >= AUTO_PAUSE_SECONDS and state == State.RECORDING:
			pause()
			auto_paused = true
		return
	ride.elapsed += 1


func pause() -> void:
	auto_paused = false
	if state != State.RECORDING:
		return
	ride.pauses.append([ride.elapsed, null])
	_log({"pause": ride.elapsed})
	state = State.PAUSED
	state_changed.emit()


func resume() -> void:
	if state != State.PAUSED:
		return
	ride.pauses.back()[1] = ride.elapsed
	_log({"resume": ride.elapsed})
	auto_paused = false
	_still = 0
	state = State.RECORDING
	state_changed.emit()


func lap() -> void:
	var index: int = ride.samples.t.size()
	if state == State.IDLE or index <= ride.laps.back():
		return
	ride.laps.append(index)
	_log({"lap": index})


## Ends the ride and returns it with its summary. current.jsonl stays until save or discard.
func finish() -> Dictionary:
	if state == State.PAUSED:
		ride.elapsed = ride.pauses.pop_back()[0]  # the ride ended when the rider stopped, not when Finish was held
	if _timer:
		_timer.stop()
	_flush()
	state = State.IDLE
	RideMetrics.finalize(ride)
	state_changed.emit()
	return ride


## Pedalling means power or cadence above 0; it starts, pauses and resumes a ride.
static func is_pedalling(values: Dictionary) -> bool:
	return [values.get("power"), values.get("cadence")].any(func(v): return v != null and v > 0)


## Remembers where the ride is (workout, route, trainer) so an interrupted ride can continue in place.
func note(key: String, value: Variant) -> void:
	ride[key] = value
	_log({"note": {key: value}})
	_flush()


## Carries on a recovered ride: paused until the rider pedals, appending to the same current.jsonl.
func continue_ride(recovered: Dictionary) -> void:
	ride = recovered
	latest = {}
	ride.pauses.append([ride.elapsed, null])
	_log({"pause": ride.elapsed})
	_flush()
	state = State.PAUSED
	auto_paused = true
	_still = 0
	if _timer:
		_timer.start(1.0)
	state_changed.emit()


## The screen stays on while a ride is recording or paused.
func wants_screen_on() -> bool:
	return state != State.IDLE


func has_unfinished() -> bool:
	return state == State.IDLE and FileAccess.file_exists(current_path)


## Rebuilds the unfinished ride from current.jsonl; returns {} when it can't be read.
func recover() -> Dictionary:
	var lines := FileAccess.get_file_as_string(current_path).split("\n", false)
	var head = JSON.parse_string(lines[0]) if lines.size() > 0 else null
	if not head is Dictionary or not head.has("start"):
		return {}
	var recovered := new_ride(int(head.start), int(head.ftp))
	for i in range(1, lines.size()):
		var entry = JSON.parse_string(lines[i])
		if not entry is Dictionary:
			continue  # the line being written when the app closed
		if entry.has("t"):
			append_sample(recovered, entry)
			recovered.elapsed = int(entry.t) + 1
		elif entry.has("lap"):
			recovered.laps.append(int(entry.lap))
		elif entry.has("pause"):
			recovered.pauses.append([int(entry.pause), null])
		elif entry.has("resume") and not recovered.pauses.is_empty():
			recovered.pauses.back()[1] = int(entry.resume)
		elif entry.get("note") is Dictionary:
			recovered.merge(entry.note, true)
	if not recovered.pauses.is_empty() and recovered.pauses.back()[1] == null:
		recovered.pauses.back()[1] = recovered.elapsed
	RideMetrics.finalize(recovered)
	return recovered


## Removes the in-progress file once the ride is saved or discarded.
func discard_current() -> void:
	_unflushed.clear()
	DirAccess.remove_absolute(current_path)


static func new_ride(start: int, ftp: int) -> Dictionary:
	var samples := {"t": [], "distance": []}
	for key in INPUTS:
		samples[key] = []
	return {"id": str(start), "start": start, "ftp": ftp, "samples": samples, "laps": [0], "pauses": [], "elapsed": 0}


static func append_sample(target: Dictionary, sample: Dictionary) -> void:
	var s: Dictionary = target.samples
	var speed = sample.get("speed")
	s.t.append(int(sample.t))
	s.distance.append((s.distance.back() if s.distance.size() else 0.0) + (speed if speed != null else 0.0))
	for key in INPUTS:
		s[key].append(sample.get(key))


func _log(entry: Dictionary) -> void:
	_unflushed.append(JSON.stringify(entry))


func _flush(create := false) -> void:
	if _unflushed.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(current_path.get_base_dir())
	var mode := FileAccess.WRITE if create or not FileAccess.file_exists(current_path) else FileAccess.READ_WRITE
	var file := FileAccess.open(current_path, mode)
	if file == null:
		push_error("Cannot write %s: %s" % [current_path, error_string(FileAccess.get_open_error())])
		return  # keep the lines for the next flush
	file.seek_end()
	file.store_string("\n".join(_unflushed) + "\n")
	_unflushed.clear()
