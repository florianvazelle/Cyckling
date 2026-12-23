extends Node
## Probe-only stand-in for a connected Bluetooth smart trainer: the HUD shows it like a real one (no Your effort row,
## since it is not a SimulatedTrainer). Same power model as SimulatedTrainer: effort is the rider's cadence.

signal state_changed
signal failed(message: String)

var display_name := "KICKR CORE 9720"
var controllable := true
var state := "connected"
var effort := 0
var values := {"power": 0, "cadence": 0, "speed": null}
var _erg = null
var _grade := 0.0


func kind_label() -> String:
	return "controllable trainer"


func set_erg(watts: int) -> void:
	_erg = watts
	_update()


func set_simulation(grade_pct: float, _wind_mps: float) -> void:
	_erg = null
	_grade = grade_pct
	_update()


func _update() -> void:
	var power: int = _erg if _erg != null else TrainerService.gear_watts(TrainerService.START_GEAR, effort, 84.0, _grade)
	values = {"power": power if effort > 0 else 0, "cadence": effort, "speed": null}
