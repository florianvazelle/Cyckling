# Design

## Context

See proposal.md for why. Current pieces this builds on:

- `UI.error_label(parent)` (scenes/ui.gd) makes a red, wrapping `ErrorLabel`. Seven screens keep one in a `_message` or `_error` field.
- The ride screen's `_say(text)` / `flash(text, seconds)` (scenes/ride_screen.gd) shows a `WarnLabel` in `_message_box`, a CenterContainer in the HUD bottom row. It fades with `UI.fade_visible` and clears after a timer. `free_ride_world.gd` calls `_hud.flash` for the camera view name.
- `UI._cover_for(tree)` already adds a CanvasLayer (layer 128) to the tree root for scene transitions and themes it itself (`theme = theme()`), because a CanvasLayer is out of the window theme's reach.
- `Trainer.message(text)` is emitted from `trainer_service.gd` for refused devices, failures, `BleDevice.failed`/`message`, reconnected and disconnected. Only the devices and ride screens connect to it.
- Theme already has `OkLabel`, `WarnLabel` and `ErrorLabel` and colours `C.ok/warn/error`. `UI.icon(parent, name, tint, size)` draws themed icons.
- Reduce motion (ui-motion spec): fades of at most about 0.12 s only.

## Goals / Non-Goals

**Goals:**
- One component and one call for every result or event message, with the kind known at the call site.
- No screen keeps its own result label.

**Non-Goals:**
- A queue or history of notifications, and action buttons inside a notification ("Undo", "Open").
- Inline form validation labels (workout editor, profile name, profile picker, FTP field): untouched.
- Device card states on the devices screen (held, calibrating): they stay on the cards.

## Decisions

### An autoload `Notify` (CanvasLayer), not a per-screen node or a static in `UI`
`Notify` is added to `[autoload]` after `Trainer`. Its `_ready` connects `Trainer.message`, so trainer messages reach every screen with no screen code (spec: App-wide layer). Being in the tree from start means it survives `UI.go` scene changes for free.
- *Alternative:* a lazily created layer static in `UI`, like `_cover_for`. Rejected: nothing would connect `Trainer.message` before the first screen calls it, and static state across scenes is harder to reset in tests.
- *Cost:* the autoload-name gotcha. Code compiled by `-s` runners must not name `Notify` at compile time. `tests/run_tests.gd` already avoids screens that use `Trainer`, so screens can name `Notify` the same way they name `Trainer`. Pure scripts under `scripts/` must not call it: they keep returning `{ok, message}` and the screen raises the notification.

Layer number 129, above the scene-change cover (128), so a notification raised just before `UI.go` stays visible through the fade.

### API
```
Notify.say(text: String, kind := "info", seconds := 0.0)  # kind: ok, info, warn, error; 0 = default lifetime. Not show(): CanvasLayer has one
Notify.result(result: Dictionary)                          # {ok, message}: ok or error; "" message shows nothing
Notify.clear()
```
`Notify.result` replaces `UI.show_result` from the previous fix, which is removed. Same text and kind as the one shown restarts its timer (spec: One notification at a time). Default lifetime: 3 s for ok and info, none for warn and error.

### Trainer messages carry their kind
`signal message(text: String, kind: String)` on `TrainerService`, and `BleDevice.message` stays good news (ok), `BleDevice.failed` is error. Kinds: reconnected and "ERG is back" ok, disconnected warn, refused or failed error (spec delta: trainer-connection). A kind string rather than an `ok` bool, because disconnected is neither a success nor a failure.
- The ride screen's own `Trainer.message.connect(_say)` and the devices screen's connection are removed: `Notify` already shows them.
- The 8 handlers in `tests/test_trainer.gd` and the one in `tests/trainer_check.gd` take the second argument. Tests may also assert the kind of the reconnected / disconnected messages.

### Placement through an anchor group
`Notify` places its box from the current scene. A screen marks a Control with the group `notify_anchor`, and `Notify` centres its box horizontally on that Control's global rect:
- `UI.footer` adds its bar to the group (`notify_side` defaults to `"above"`): the box's bottom sits just above the footer.
- The ride screen adds `_message_box` with `notify_side = "line"`: the box is centred in the old message line, and the line grows to the box's height while it shows, as the old label made it do. In the compact layout that line sits in the overlay just above the bottom strip.
- The route editor adds its map with `notify_side = "bottom"`: at the bottom inside the map. A "line" or "bottom" anchor wins over a footer.
- No anchor (modals, screens without a footer): bottom centre of the window with the screen margin.

The box's width is capped at the anchor's width (and the window width minus margins) and its label autowraps. It is re-placed on `get_tree().root.size_changed` and on each show, and follows its anchor and its wrapped height every frame while shown (an autowrapped label knows its height only once it has its width).

### Look and input
A PanelContainer with the `HudPanel` style (opaque enough over 3D and menus), a kind icon (`UI.icon`, tinted `C.<kind>`) and a label using `OkLabel` / `WarnLabel` / `ErrorLabel` / plain for info. `mouse_filter` is IGNORE on the layer's full-rect root and STOP on the box only, so clicks outside pass (spec: App-wide layer). Clicking the box dismisses it, and so does `ui_cancel` when no modal is open. That check goes in `Notify._unhandled_input`, so modals and screens that handle cancel first keep it.

### Motion and accessibility
Show and hide through `UI.fade_visible` (it already honours Reduce motion). A short slide-up only when motion is allowed. The label sets `accessibility_live` to assertive for warn and error and polite for ok and info (spec: Screen readers). This is the Godot 4.5+ `Control` property; check it is announced on Linux AT-SPI under gl_compatibility (task 1.4).

## Risks / Trade-offs

- [A notification covers part of a screen at 593×356] → anchor above the footer, width cap, and `hud_fit_check.gd` / `ui_check.gd` cases for a long error on the smallest window.
- [Errors that used to stay next to the list now sit in a floating box and can be dismissed by mistake] → errors never time out; only a click on them, cancel or a newer message removes them.
- [Trainer messages now show over the first-run tour or modals] → layer 129 is above modals by design: a dropped trainer matters more. Revisit if the tour looks cluttered.
- [`accessibility_live` not announced on some platform] → the text is still visible; note it and keep going (task 1.4).
- [Messages during scripted runs (`scripts/bench.gd`, demo mode)] → `Notify` only draws, it writes nothing to `user://`, so no new demo-mode leak.

## Migration Plan

Code only, no stored data. Screens move one at a time. Each screen loses its `_message` / `_error` result label in the same task that moves its calls. Rollback is reverting the change.

## Open Questions

- Whether `accessibility_live` works under gl_compatibility on Android TalkBack as well as Linux. It doesn't change the design: it is a property set or not.
