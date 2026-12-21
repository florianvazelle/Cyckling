class_name WorkoutPlayer
extends Node
## Runs an expanded workout on the trainer, advancing one recorded second at a time.

signal block_changed
signal completed
signal test_ended

const ON_FEEL_MAX_SECONDS := 40
const FAIL_RATIO := 0.8  # ramp test: under this share of the step target...
const FAIL_SECONDS := 10  # ...for this many recorded seconds in a row ends the test

var workout_name := ""
var segments := []  # a copy: extend changes durations for this ride only
var ftp := 200
var offset := 0.0  # -0.5 .. 0.5
var elapsed := 0  # workout seconds, excluding pauses
var index := 0
var done := false
var ends_on_failure := false
## The workout's ERG switch: on at the start of every workout; off, the road grade and virtual gears drive the trainer.
var erg := true
var _under := 0  # recorded seconds in a row under FAIL_RATIO of the step target
var trainer: TrainerService
var recorder: RideRecorder


func setup(name: String, workout_segments: Array, rider_ftp: int, trainer_service: TrainerService, ride_recorder: RideRecorder) -> void:
	workout_name = name
	segments = workout_segments.duplicate(true)
	ftp = rider_ftp
	trainer = trainer_service
	recorder = ride_recorder
	recorder.ticked.connect(tick)
	recorder.state_changed.connect(func(): _under = 0)  # a rider who stops dead is auto-paused, not failed
	_apply()


func tick() -> void:
	if done:
		return
	elapsed += 1
	if ends_on_failure and index > 0 and index < segments.size() - 1:
		var power = recorder.ride.samples.power.back()
		_under = _under + 1 if (power if power != null else 0) < FAIL_RATIO * current_target() else 0
		if _under >= FAIL_SECONDS:
			_under = 0
			index = segments.size() - 1
			elapsed = block_start(index)
			recorder.lap()
			block_changed.emit()
			_apply()
			test_ended.emit()
			return
	_advance()
	_apply()


func block_start(i: int) -> int:
	var start := 0
	for j in i:
		start += segments[j].duration
	return start


func total_duration() -> int:
	return block_start(segments.size())


func current() -> Dictionary:
	return segments[mini(index, segments.size() - 1)]


func next_block() -> Dictionary:
	return segments[index + 1] if index + 1 < segments.size() else {}


func block_time_left() -> int:
	return block_start(index) + current().duration - elapsed


## Target watts for a block at seconds into it, including the intensity offset.
func target_watts(block: Dictionary, seconds_in := 0.0) -> int:
	var pct: float = block.from + (block.to - block.from) * clampf(seconds_in / block.duration, 0.0, 1.0)
	return roundi(pct / 100.0 * ftp * (1.0 + offset))


func current_target() -> int:
	return target_watts(current(), elapsed - block_start(index))


## Ridden on the road grade and gears rather than an ERG target: a free ride block, or a short sprint.
static func is_on_feel(block: Dictionary) -> bool:
	return block.get("free", false) or (block.duration < ON_FEEL_MAX_SECONDS and maxf(block.from, block.to) > 100.0)


func set_erg(on: bool) -> void:
	erg = on
	_apply()


func skip() -> void:
	if done:
		return
	elapsed = block_start(index) + current().duration
	_advance()
	_apply()


## Puts a fresh player back where an interrupted ride left it, without laps (the ride already has them).
func resume_at(at: int, intensity: float) -> void:
	elapsed = at
	while index + 1 < segments.size() and elapsed >= block_start(index + 1):
		index += 1
	set_offset(intensity)


func extend() -> void:
	if not done:
		current().duration += 60


func set_offset(value: float) -> void:
	offset = clampf(snappedf(value, 0.05), -0.5, 0.5)
	_apply()


func _advance() -> void:
	while not done and elapsed >= block_start(index) + current().duration:
		index += 1
		if index >= segments.size():
			done = true
			completed.emit()
			return
		recorder.lap()
		block_changed.emit()


func _apply() -> void:
	if done:
		return
	if not erg or is_on_feel(current()):
		if trainer.mode != TrainerService.Mode.SIMULATION:
			trainer.set_mode(TrainerService.Mode.SIMULATION)
		return
	var target := current_target()
	if trainer.mode != TrainerService.Mode.ERG:
		trainer.erg_watts = target
		trainer.set_mode(TrainerService.Mode.ERG)
	elif trainer.erg_watts != target:
		trainer.set_erg(target)
