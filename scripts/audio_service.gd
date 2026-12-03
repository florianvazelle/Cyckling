class_name AudioService
extends Node
## Music, workout cues, free ride ambient sound, and their volumes. Audio files are rendered with nota (tools/make_audio.py).

signal cue_played(name: String)

const DEFAULTS := {"music": 0.6, "ambient": 0.6, "cues": 0.9, "mute": false}
const MUSIC := {"menu": "res://assets/audio/menu_theme.ogg", "ride": "res://assets/audio/ride_theme.ogg"}
const CUES := {"countdown": "res://assets/audio/cue_countdown.ogg", "effort": "res://assets/audio/cue_effort.ogg",
	"complete": "res://assets/audio/cue_complete.ogg"}
const AMBIENT_BED := "res://assets/audio/ambient_bed.ogg"
const DUCK_DB := -10.0
const WIND_FULL_SPEED := 14.0  # m/s where the wind reaches full level
const WIND_MIX_RATE := 22050.0

var settings_path := "user://audio.json"
var settings := DEFAULTS.duplicate()
var music_name := ""
var ducked := false
var wind_target := 0.0
var _music: AudioStreamPlayer
var _cue: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _wind_playback: AudioStreamGeneratorPlayback
var _wind_level := 0.0
var _noise := 0.0
var _rng := RandomNumberGenerator.new()
var _duck_left := 0.0
var _watched: WorkoutPlayer  # the workout whose countdown is played; freed when its ride screen closes


func _init() -> void:
	for bus in ["Music", "Ambient", "Cues"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_music = _player("Music")
	_cue = _player("Cues")
	_ambient = _player("Ambient")
	_wind = _player("Ambient")
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = WIND_MIX_RATE
	generator.buffer_length = 0.25
	_wind.stream = generator


func _ready() -> void:
	load_settings()


func _exit_tree() -> void:
	for player in [_music, _cue, _ambient, _wind]:
		player.stop()
		player.stream = null  # release the streams before the engine shuts down
	_wind_playback = null


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func load_settings() -> void:
	settings = DEFAULTS.duplicate()
	var stored = JsonFile.read(settings_path)
	if stored is Dictionary:
		for key in DEFAULTS:
			if stored.has(key) and typeof(stored[key]) in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
				settings[key] = stored[key] if key == "mute" else clampf(stored[key], 0.0, 1.0)
	apply()


## kind is "music", "ambient" or "cues"; value is 0..1.
func set_volume(kind: String, value: float) -> void:
	settings[kind] = clampf(value, 0.0, 1.0)
	JsonFile.write(settings_path, settings)
	apply()


func set_mute(on: bool) -> void:
	settings.mute = on
	JsonFile.write(settings_path, settings)
	apply()


func apply() -> void:
	AudioServer.set_bus_mute(0, settings.mute)
	for kind in ["music", "ambient", "cues"]:
		var db := linear_to_db(settings[kind]) if settings[kind] > 0.0 else -80.0
		if kind == "music" and ducked:
			db += DUCK_DB
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(kind.capitalize()), db)


## Plays a looping theme; asking for the theme already playing does nothing, so screen changes don't restart it.
func play_music(name: String) -> void:
	if name == music_name:
		return
	music_name = name
	var stream: AudioStreamOggVorbis = load(MUSIC[name])
	stream.loop = true
	_music.stream = stream
	_music.play()


func play_cue(name: String) -> void:
	var stream: AudioStream = load(CUES[name])
	_cue.stream = stream
	_cue.play()
	cue_played.emit(name)
	ducked = true
	_duck_left = stream.get_length() + 0.15
	apply()


## Free ride: countryside bed and wind noise on or off.
func set_ambient(on: bool) -> void:
	if on:
		var bed: AudioStreamOggVorbis = load(AMBIENT_BED)
		bed.loop = true
		_ambient.stream = bed
		_ambient.play()
		_wind.play()
		_wind_playback = _wind.get_stream_playback()
	else:
		_ambient.stop()
		_wind.stop()
		_wind_playback = null
		wind_target = 0.0


func set_speed(speed_mps: float) -> void:
	wind_target = wind_amplitude(speed_mps)


## Wind level for a speed: silent when stopped, full at WIND_FULL_SPEED, rising faster at higher speed.
static func wind_amplitude(speed_mps: float) -> float:
	return pow(clampf(speed_mps / WIND_FULL_SPEED, 0.0, 1.0), 1.5)


## Countdown before each block change, effort cue for blocks above FTP (including a first block), completion cue.
func watch_workout(player: WorkoutPlayer, recorder: RideRecorder) -> void:
	if maxf(player.current().from, player.current().to) > 100.0:
		play_cue("effort")
	_watched = player
	if not recorder.ticked.is_connected(_on_workout_tick):  # connected once; the player changes per workout
		recorder.ticked.connect(_on_workout_tick)
	player.block_changed.connect(func():
		var block := player.current()
		if maxf(block.from, block.to) > 100.0:
			play_cue("effort"))
	player.completed.connect(play_cue.bind("complete"))


func _on_workout_tick() -> void:
	var player := _watched
	if is_instance_valid(player) and not player.done and player.block_time_left() in [1, 2, 3] \
			and not player.next_block().is_empty():
		play_cue("countdown")


func _process(delta: float) -> void:
	if ducked:
		_duck_left -= delta
		if _duck_left <= 0.0:
			ducked = false
			apply()
	if _wind_playback:
		for i in _wind_playback.get_frames_available():
			_noise = lerpf(_noise, _rng.randf_range(-1.0, 1.0), 0.08)  # one-pole low-pass: a soft rush, not hiss
			_wind_level = move_toward(_wind_level, wind_target, 0.0002)
			var v := _noise * _wind_level * 2.0
			_wind_playback.push_frame(Vector2(v, v))
