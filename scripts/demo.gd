class_name Demo
## A short, unsaved ride on the simulated trainer, to try the app without a trainer.

const CHOICES := {"free": "Free ride", "workout": "Sweet Spot 3x12", "climb": "Alpe d'Huez"}
const WORKOUT := "sweet-spot-3x12"
const CLIMB := "alpe-dhuez"
## A demo ends by itself after this much moving time.
const SECONDS := 900
const EFFORT_FTP := 0.7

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
