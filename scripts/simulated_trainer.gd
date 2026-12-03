class_name SimulatedTrainer
extends Node
## Trainer for development, demos and riding without hardware. The ride screen's harder/easier keys
## (RideKeys) and Effort buttons change the rider's effort; in ERG the trainer holds the target instead.

signal state_changed
signal failed(message: String)

var display_name := "Simulated trainer"
var controllable := true
var state := "connected"
var effort := 0
var values := {"power": 0, "cadence": 0, "speed": null}
var _erg = null


func kind_label() -> String:
	return "simulated, controllable"


func set_erg(watts: int) -> void:
	_erg = watts
	_update()


func set_level(_percent: int) -> void:
	_erg = null
	_update()


func set_simulation(_grade_pct: float, _wind_mps: float) -> void:
	_erg = null
	_update()


func _update() -> void:
	var pedalling := effort > 0
	values = {"power": (_erg if _erg != null else effort) if pedalling else 0, "cadence": 90 if pedalling else 0, "speed": null}
