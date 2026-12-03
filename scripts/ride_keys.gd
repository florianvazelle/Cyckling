class_name RideKeys
## The ride's keyboard keys. The ride screen handles keys and lists them ("?") from this one table,
## so a key cannot work without being listed.

## keys: keycodes, or a one-character string matched on the typed character (layout independent).
const KEYS := [
	{"keys": [KEY_UP, KEY_PAGEUP], "action": "harder", "text": "Harder: gear up, more effort or +", "repeat": true},
	{"keys": [KEY_DOWN, KEY_PAGEDOWN], "action": "easier", "text": "Easier: gear down, less effort or −", "repeat": true},
	{"keys": [KEY_SPACE], "action": "pause", "text": "Pause or resume the ride"},
	{"keys": [KEY_L], "action": "lap", "text": "Start a new lap"},
	{"keys": [KEY_V], "action": "camera", "text": "Next camera view"},
	{"keys": ["?"], "action": "help", "text": "Show or hide this list"},
]


## The action of a key press, or "" when it is not a ride key.
static func action_for(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return ""
	for entry in KEYS:
		if key.echo and not entry.get("repeat", false):
			continue
		for k in entry.keys:
			if (k is String and key.unicode == k.unicode_at(0)) or (k is int and key.keycode == k):
				return entry.action
	return ""


## ["Up", "PageUp"]: an entry's key names, as UI.keycap takes them.
static func key_names(entry: Dictionary) -> Array:
	return entry.keys.map(func(k): return k if k is String else OS.get_keycode_string(k))


## What harder/easier changes now: "gear", "effort" (the simulated rider), "intensity" (a workout), "erg",
## "level", or "" when nothing can change. mode_pair: the HUD has its ERG/level pair (indoor, controllable).
## with_effort false gives the trainer-side setting, which the HUD's labelled − + pair changes.
static func target(service: TrainerService, in_workout: bool, mode_pair: bool, with_effort := true) -> String:
	if service.gears_active():
		return "gear"
	if with_effort and service.trainer is SimulatedTrainer:
		return "effort"
	if in_workout:
		return "intensity"
	if mode_pair and service.mode != TrainerService.Mode.SIMULATION:  # in simulation the road sets the resistance
		return "erg" if service.mode == TrainerService.Mode.ERG else "level"
	return ""


## Harder (+1) or easier (−1): a gear while virtual shifting is in use, else 10 W of effort on the
## simulated trainer, else the HUD's + or − (on_control gets "plus" or "minus").
static func apply(direction: int, service: TrainerService, on_control: Callable) -> void:
	var kind := target(service, false, false)
	if kind == "gear":
		service.shift(direction)
	elif kind == "effort":
		var sim: SimulatedTrainer = service.trainer
		sim.effort = clampi(sim.effort + 10 * direction, 0, 2000)
		sim._update()
	else:
		on_control.call("plus" if direction > 0 else "minus")
