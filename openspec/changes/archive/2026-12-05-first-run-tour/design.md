# Design

## Context

Navigation is `UI.go(tree, scene)` between whole scenes. main_menu.gd already redirects to the picker on launch through a static `_asked`. Trainer.remembered (devices.json, app-wide) holds the last trainer; the simulated trainer is never saved. The FTP default and its Home reminder live in RiderProfile.

## Goals / Non-Goals

**Goals:** a tour in the existing screens, a few lines each; the next-step rule testable in run_tests.gd.

**Non-Goals:** a tour framework, overlays or coach marks, a new FTP screen, persisting the simulated-trainer choice (trainer_service.gd belongs to other work).

## Decisions

- **State**: `FirstRunTour.step` (static, `""` when not touring) in scripts/first_run_tour.gd, with a pure `next(step, has_trainer, default_ftp)`. It names no autoload, so tests compile it.
- **Routing in one place**: `FirstRunTour.go_next(tree)` advances the step and opens Devices or Home. It reads `Profile` and `Trainer` through `tree.root.get_node`, so tests still compile the script. Not Home as a router: `UI.go` ignores a second call while its cover is still fading, so Home cannot redirect again on arrival.
- **"Toured" flag in profiles.json** (RiderProfile, which already writes that app-wide file). A stored profiles.json without the key reads as toured, so upgrades skip the tour; a fresh install (no file) starts untoured. Set when step 1 is left. Alternative: graphics.json via Graphics, but its loader whitelists keys.
- **Trainer "done"**: `Trainer.remembered.has("trainer") or Trainer.trainer != null`. Covers a remembered BLE trainer, an auto-connected one and the simulated trainer chosen this session.
- **FTP step as a modal on Home**: ends on Home naturally; answers call `Profile.ftp_nudge_answered` so the Home card does not repeat the question at once.
- **Fixed "of 3"**: a skipped devices step goes from 1 to 3. Counting ahead needs the picked rider's FTP before it is picked.
- **Devices Back (Esc) during the tour** returns to step 1, where a tile or Add rider always goes on, so Esc never strands.

## Risks / Trade-offs

- [The rider quits on step 1] → the tour shows again next launch, which is right: nothing was chosen.
- [Captures read the real user://] → the real profiles.json has no `toured` key, so it reads as toured; tour captures set the step in a scratch scene and press nothing.
