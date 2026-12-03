# Spec Delta

## ADDED Requirements

### Requirement: Fits small windows
In a window of 800×480 or larger, the whole ride HUD SHALL fit inside the window with no control outside it, overlapping another, or under 44 px. Below 900×560 logical, the controls card SHALL float over the HUD instead of taking space, and show only Pause or Resume, Lap, Finish, Camera, "?" and a "More" button. "More" opens the other controls in a card that Esc, "More" again or its Close button closes.

#### Scenario: Smallest supported window
- **WHEN** a workout ride is shown in an 800×480 window
- **THEN** the controls card, metrics card, banner, lap card and chart all lie inside the window, and no control is outside it or overlapping another

#### Scenario: More controls
- **WHEN** the rider presses "More" during a workout in an 800×480 window
- **THEN** a card shows the effort, Skip, +1 min and the labelled harder/easier pair, and Esc closes it

#### Scenario: Controls float in small windows
- **WHEN** the controls appear during a ride in an 800×480 window
- **THEN** they lie over the HUD below the metrics card, and the metrics card, lap card and chart keep their places

#### Scenario: Large window unchanged
- **WHEN** a ride is shown in a 1280×720 window
- **THEN** the controls card shows all its controls with no "More" button
