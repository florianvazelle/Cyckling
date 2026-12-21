class_name Demo
## A short, unsaved ride on the simulated trainer, to try the app without a trainer.

const CHOICES := {"free": "Free ride", "workout": "Sweet Spot 3x12", "climb": "Alpe d'Huez"}
const WORKOUT := "sweet-spot-3x12"
const CLIMB := "alpe-dhuez"
## A demo ends by itself after this much moving time.
const SECONDS := 900
## The pretend rider pedals at CADENCE in the gear that gives about EFFORT_FTP of FTP on the flat.
const EFFORT_FTP := 0.7
const CADENCE := 85

static var active := false


static func start(tree: SceneTree, choice: String) -> void:
	prepare(choice, tree.root.get_node("Trainer"))
	UI.go(tree, "free_ride")


## Selects the ride for a choice ("free", "workout" or "climb") and switches to the simulated trainer.
static func prepare(choice: String, service: TrainerService) -> void:
	active = true
	WorkoutLibrary.selected = {}
	RouteLibrary.selected = null
	RouteLibrary.selected_id = ""
	if choice == "workout":
		var t := WorkoutLibrary.template(WORKOUT)
		WorkoutLibrary.selected = {"name": t.name, "template": t.id, "segments": WorkoutLibrary.expand(t, {})}
	elif choice == "climb":
		RouteLibrary.selected = RouteLibrary.load_route(CLIMB)
		RouteLibrary.selected_id = CLIMB
	service.use_simulated()


## Sets the simulated rider pedalling hands-off: CADENCE rpm in the gear closest to EFFORT_FTP × ftp on the flat.
static func start_rider(service: TrainerService, ftp: int) -> void:
	var best := TrainerService.START_GEAR
	for g in range(1, TrainerService.GEARS + 1):
		var watts := TrainerService.gear_watts(g, CADENCE, service.rider_mass_kg, 0.0)
		if absf(watts - EFFORT_FTP * ftp) < absf(TrainerService.gear_watts(best, CADENCE, service.rider_mass_kg, 0.0) - EFFORT_FTP * ftp):
			best = g
	service.gear = best
	service.trainer.effort = CADENCE
	service.trainer._update()
	service.shift(0)  # resends the gear's power target
