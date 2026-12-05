class_name FirstRunTour
## The first-launch tour: who's riding, then the trainer, then the FTP. Home (main_menu.gd) routes between
## the steps; the screens only read `step` to drop their Back and show their place.

const STEPS := ["account", "devices", "ftp"]

## The step shown now, "" when no tour is running.
static var step := ""


## The step after `after` ("" to start): devices only without a trainer, ftp only at the default FTP; "" ends it.
static func next(after: String, has_trainer: bool, default_ftp: bool) -> String:
	var wanted := {"account": true, "devices": not has_trainer, "ftp": default_ftp}
	for i in range(STEPS.find(after) + 1, STEPS.size()):
		if wanted[STEPS[i]]:
			return STEPS[i]
	return ""


## "Step 2 of 3" for a step of the tour.
static func progress(of_step: String) -> String:
	return TranslationServer.translate("Step %d of %d") % [STEPS.find(of_step) + 1, STEPS.size()]


## Leaves the current step for the next one that applies: Devices, or Home (which asks the FTP question).
## Picking the rider finishes the tour for later launches. Reads the autoloads by path, so tests can compile this.
static func go_next(tree: SceneTree) -> void:
	var profile = tree.root.get_node("Profile")
	var trainer = tree.root.get_node("Trainer")
	if step == "account":
		profile.finish_tour()
	var connected: bool = trainer.trainer != null and trainer.trainer.state == "connected"  # remembered but off still needs Devices
	step = next(step, connected,
		profile.data.ftp_w == RiderProfile.DEFAULTS.ftp_w)
	UI.go(tree, "devices_screen" if step == "devices" else "main_menu")
