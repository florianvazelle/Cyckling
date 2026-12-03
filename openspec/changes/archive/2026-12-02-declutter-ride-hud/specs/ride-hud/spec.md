# Spec Delta

## ADDED Requirements

### Requirement: Large-window layout
In windows of 900×560 logical or larger, the metrics card SHALL sit alone at the top, centred horizontally, whether or not heart rate is shown. The ride controls, the adjustment rows and the Camera, Settings and "?" buttons SHALL share one action card at the bottom-left, beside the lap card and above the chart. Between the top and bottom rows, the HUD SHALL leave the middle of the screen to the 3D world apart from the banner and short-lived cards.

#### Scenario: Metrics centred
- **WHEN** a free ride is shown in a 1280×720 window, with or without a heart rate strap
- **THEN** the metrics card's horizontal centre is within 2 px of the window's centre, and nothing else sits in the top row

#### Scenario: Actions in one place
- **WHEN** a workout is in progress in a 1280×720 window
- **THEN** Pause, Lap, Finish, Your effort, Skip, +1 min, the intensity pair, Camera, Settings and "?" are all in one card at the bottom-left, and none is in the top row

#### Scenario: Back aligned before the ride
- **WHEN** the ride screen opens and the rider has not pedalled yet
- **THEN** Back is the first button in the action card, starting at the card's left padding with no gap before it

#### Scenario: Small windows unchanged
- **WHEN** a ride is shown in an 800×480 window
- **THEN** the controls float below the metrics card with the "More" button, as before

## MODIFIED Requirements

### Requirement: Control and mode card
The HUD SHALL show the ride controls (pause or resume, lap, finish) with Finish at the end of the row, set apart from Lap. Trainer-side adjustments SHALL be one − and + pair whose label always states what it changes now: the gear while virtual shifting is in use, else the workout intensity during a workout, else the ERG target or resistance level for a controllable trainer, with an ERG/level switch outside workouts and routes. With the simulated trainer, a separate pair labelled "Your effort" SHALL change the simulated rider's effort, with the Up and Down key hint on the same row (no key hint on touch screens). The card SHALL start with a muted line naming the trainer and its state ("Not connected" when there is none); no separate trainer card SHALL be shown.

#### Scenario: Changing ERG target
- **WHEN** the rider taps + on the pair in ERG at 140 W
- **THEN** the target rises by 10 W and the pair's label reads "ERG 150 W"

#### Scenario: Virtual shifting wins
- **WHEN** virtual shifting is in use during a workout
- **THEN** the pair's label reads like "Gear 12/24" and + shifts up one gear

#### Scenario: Workout intensity
- **WHEN** a workout is in progress on a controllable trainer without virtual shifting
- **THEN** the pair's label reads like "Intensity +5 %" and + raises the intensity by 5 %

#### Scenario: Simulated trainer
- **WHEN** a ride uses the simulated trainer
- **THEN** a pair labelled "Your effort" changes the simulated power by 10 W, separate from the trainer-side pair, and the Up and Down keycaps sit on that row

#### Scenario: Trainer status in the card
- **WHEN** a ride starts with no trainer connected
- **THEN** the action card's first line reads "Not connected" beside the Reconnect button, and no other card shows the trainer

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context and hide it when there is no context. In a workout its first line SHALL give the current block, the time left in it and its target, and a smaller second line the next block with its target in watts. On a route it SHALL show the route progress with the grade as a large number beside the profile, and SHALL NOT repeat the distance left; while the rider is on a climb, the route banner SHALL show the climb instead (see route-climbs). It SHALL show a lap card with the current lap number, its time and the best lap time, and on a route also the distance left and a small top-down map of the whole route with the rider's dot.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set at 180 W with 9:58 left and a 5-minute easy block next
- **THEN** the banner's first line reads like "Sweet spot 1 of 2 · 9:58 left · target 180 W" and its second line reads like "Next: 5:00 easy at 138 W"

#### Scenario: Last block
- **WHEN** the rider is in the last block of a workout
- **THEN** the banner's second line reads "Last block"

#### Scenario: Grade on a route
- **WHEN** the rider is on a 7.5 % section of a route, not on a climb
- **THEN** the banner shows "7.5 %" as a large number beside the whole-route elevation profile, and its text does not include the distance left

#### Scenario: No context
- **WHEN** an indoor free ride without a route or workout has started
- **THEN** no banner is shown

#### Scenario: Minimap
- **WHEN** the rider is 12 km into a 40 km route
- **THEN** the lap card shows 28 km left and the minimap shows the route's shape with the rider's dot at that point

#### Scenario: Compact window
- **WHEN** the window is compact
- **THEN** the lap card and the minimap stay visible

### Requirement: Controls hide while riding
While the ride is recording, the action card (ride controls, adjustments, Camera, Settings and "?") SHALL fade out after about 4 s without input, leaving the numbers, banner, lap card and chart. Pointer movement, a tap or click on the HUD, a ride key or a controller button SHALL bring it back and restart the timer. It SHALL stay shown before the ride starts, while it is paused, and while the key list or another HUD card asking for a choice is open.

#### Scenario: Riding without input
- **WHEN** the ride is recording and the rider touches nothing for 5 s
- **THEN** the action card is hidden and the metrics card, banner, lap card and chart stay

#### Scenario: Reaching for the controls
- **WHEN** the controls are hidden and the rider moves the mouse or taps the screen
- **THEN** the controls appear, and the tap does not also press a control underneath

#### Scenario: Controller press
- **WHEN** the controls are hidden and the rider presses + on a handlebar controller
- **THEN** the controls appear and the press also takes effect, so the pair's label shows the new value

#### Scenario: Paused
- **WHEN** the ride is paused, manually or automatically
- **THEN** the controls stay shown until the ride is recording again
