# Tasks

Run tests with `godot --headless -s tests/run_tests.gd`. For visual checks, capture the free, workout and climb demos with the logical canvas pinned to 593×356 (a real 800×480 window) and 1280×720.

## 1. Fit test first

- [x] 1.1 Add `tests/hud_fit_check.gd` (run with `godot --headless -s tests/hud_fit_check.gd`). It builds the real ride HUD in a `SubViewport` for the workout, free and climb demos at 593×356 and 1280×720, both waiting and riding. It asserts that `LayoutCheck.problems` is empty and that the page's minimum size fits. It is a separate script because `run_tests.gd` runs tests in `_init`, where the autoloads and frames the HUD needs don't exist yet, and it writes its ride files under `user://tests/hud_fit`. Verify: it fails today, naming Camera and "?" as outside the window, and passes at 1280×720.

## 2. Collapsed controls

- [x] 2.1 Add the overlay layer. When compact, `_fit()` moves the controls card's holder into it, below the metrics card. It moves the secondary rows (time of day, effort, Skip/+1 min, ERG, labelled pair) into a "More" card and shows a second button row with "More". Esc, "More" or Close closes the "More" card, and having it open pauses the auto-hide. Going back to a large window moves everything back. Verify: at 1280×720 the controls look as they do today with no "More". At 593×356 the controls float below the metrics card, "More" opens the rows, and + in the card changes the pair's value.
- [x] 2.2 When compact, move Camera and "?" into the controls card's second row, and the message box into the overlay above the bottom row. Verify: the 593×356 capture shows Camera and "?" in the controls card, and the fit check no longer reports them outside the window.
- [x] 2.3 Add the French row for "More". Verify: `tests/test_language.gd` passes.

## 3. Shorter stack

- [x] 3.1 When compact, put the chart strip in the bottom row beside the lap card, hide "best", set the minimap to 90×56, and show the workout banner on one line cut with an ellipsis. On routes, show the grade beside a column with the text and a 30 px profile. Verify: `tests/hud_fit_check.gd` passes at 593×356 and 1280×720 for all three rides, and the captures at 593×356 show every card inside the window.

## 4. Integration check

- [x] 4.1 Re-capture all three demos at 593×356 and 1280×720, and run the full suite. Verify: 0 failures, `LayoutCheck` is empty at both sizes, and the 1280×720 captures match the `ride-hud-hierarchy` ones.

## Workflow follow-up

- Archive after review, then re-run `/impeccable critique HUD`.
