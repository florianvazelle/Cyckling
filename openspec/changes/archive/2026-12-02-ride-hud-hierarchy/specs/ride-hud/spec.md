# Spec Delta

## MODIFIED Requirements

### Requirement: Metrics card
During a ride, a metrics card at the top SHALL show power as the largest number, then speed, cadence and heart rate (when present), with power as % FTP and W/kg as a smaller line and elapsed moving time and distance as a readable line in the text colour. Power SHALL keep its large size unless the window is narrow (under 900 px wide), whatever its height. During a workout block with a watt target, the target SHALL appear beside the power number. The heart rate tile SHALL stay hidden until a heart rate value arrives during the ride. Other absent values SHALL show as "–".

#### Scenario: Focal number
- **WHEN** a ride is in progress at 250 W
- **THEN** the power value is the largest text on the HUD and its line shows the % of FTP and W/kg

#### Scenario: Short but wide window
- **WHEN** a ride is shown in a 1900×513 window
- **THEN** power keeps its large focal size and is visibly larger than speed, cadence and heart rate

#### Scenario: Narrow window
- **WHEN** a ride is shown in a window under 900 px wide
- **THEN** power uses the smaller metric size and stays the first number in the card

#### Scenario: Time and distance
- **WHEN** a ride has run 42 minutes over 18.4 km
- **THEN** the metrics card shows "0:42:00 · 18.4 km" in the text colour, at a size readable from the saddle rather than the small muted size

#### Scenario: Target beside power
- **WHEN** a workout block targets 180 W and the rider makes 176 W
- **THEN** the power value reads "176" with "/ 180 W" beside it

#### Scenario: No watt target
- **WHEN** a free ride is in progress, or the workout block is ridden on feel
- **THEN** no target is shown beside the power value

#### Scenario: No heart rate strap
- **WHEN** no heart rate value has arrived during the ride
- **THEN** the metrics card shows no heart rate tile, and the tile appears once a value arrives

### Requirement: Control and mode card
The HUD SHALL show the ride controls (pause or resume, lap, finish) with Finish at the end of the row, set apart from Lap. Trainer-side adjustments SHALL be one − and + pair whose label always states what it changes now: the gear while virtual shifting is in use, else the workout intensity during a workout, else the ERG target or resistance level for a controllable trainer, with an ERG/level switch outside workouts and routes. With the simulated trainer, a separate pair labelled "Your effort" SHALL change the simulated rider's effort.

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
- **THEN** a pair labelled "Your effort" changes the simulated power by 10 W, separate from the trainer-side pair

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context and hide it when there is no context. In a workout its first line SHALL give the current block, the time left in it and its target, and a smaller second line the next block with its target in watts. On a route it SHALL show the route progress with the grade as a large number beside the profile, and SHALL NOT repeat the distance left. It SHALL show a lap card with the current lap number, its time and the best lap time, and on a route also the distance left and a small top-down map of the whole route with the rider's dot.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set at 180 W with 9:58 left and a 5-minute easy block next
- **THEN** the banner's first line reads like "Sweet spot 1 of 2 · 9:58 left · target 180 W" and its second line reads like "Next: 5:00 easy at 138 W"

#### Scenario: Last block
- **WHEN** the rider is in the last block of a workout
- **THEN** the banner's second line reads "Last block"

#### Scenario: Grade on a route
- **WHEN** the rider is on a 7.5 % section of a route
- **THEN** the banner shows "7.5 %" as a large number beside the elevation profile, and its text does not include the distance left

#### Scenario: No context
- **WHEN** an indoor free ride without a route or workout has started
- **THEN** no banner is shown

#### Scenario: Minimap
- **WHEN** the rider is 12 km into a 40 km route
- **THEN** the lap card shows 28 km left and the minimap shows the route's shape with the rider's dot at that point

#### Scenario: Compact window
- **WHEN** the window is compact
- **THEN** the lap card and the minimap stay visible

## ADDED Requirements

### Requirement: Controls hide while riding
While the ride is recording, the controls card and the Camera and "?" buttons SHALL fade out after about 4 s without input, leaving the numbers, banner, lap card and chart. Pointer movement, a tap or click on the HUD, a ride key or a controller button SHALL bring them back and restart the timer. They SHALL stay shown before the ride starts, while it is paused, and while the key list or another HUD card asking for a choice is open.

#### Scenario: Riding without input
- **WHEN** the ride is recording and the rider touches nothing for 5 s
- **THEN** the controls card, Camera and "?" are hidden and the metrics card, banner, lap card and chart stay

#### Scenario: Reaching for the controls
- **WHEN** the controls are hidden and the rider moves the mouse or taps the screen
- **THEN** the controls appear, and the tap does not also press a control underneath

#### Scenario: Controller press
- **WHEN** the controls are hidden and the rider presses + on a handlebar controller
- **THEN** the controls appear and the press also takes effect, so the pair's label shows the new value

#### Scenario: Paused
- **WHEN** the ride is paused, manually or automatically
- **THEN** the controls stay shown until the ride is recording again

### Requirement: Finish needs a hold
Finishing a ride from the HUD SHALL need Finish to be held for about 1 s, with a visible fill showing the progress. Releasing early SHALL cancel it and show "Hold to finish". Endings that do not come from the button (a completed workout or a demo) SHALL still finish at once.

#### Scenario: Quick tap
- **WHEN** the rider taps Finish and releases at once
- **THEN** the ride keeps recording and the HUD shows "Hold to finish"

#### Scenario: Held
- **WHEN** the rider holds Finish for 1 s
- **THEN** the ride ends and its report opens

#### Scenario: Workout complete
- **WHEN** the last block of a workout ends
- **THEN** the ride finishes and the report opens without any hold
