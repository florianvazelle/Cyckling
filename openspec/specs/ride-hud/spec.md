# ride-hud Specification

## Purpose

Defines what the rider sees during a ride and where, so the key numbers are found at a glance from the saddle in every kind of ride.

## Requirements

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
The HUD SHALL show the ride controls (pause or resume, lap, finish) with Finish at the end of the row, set apart from Lap. Trainer-side adjustments SHALL be one − and + pair whose label always states what it changes now: the gear while gears are in use, else the workout intensity during a workout. A workout SHALL add an ERG switch to the card; free rides and real road rides SHALL have none. With the simulated trainer, a separate pair labelled "Your effort" SHALL change the simulated rider's cadence in rpm, with the Up and Down key hint on the same row (no key hint on touch screens). The card SHALL start with a muted line naming the trainer and its state ("Not connected" when there is none); no separate trainer card SHALL be shown.

#### Scenario: Gear on a free ride
- **WHEN** a free ride runs on a controllable trainer
- **THEN** the pair's label reads like "Gear 12/24", + shifts up one gear, and no ERG switch is shown

#### Scenario: Virtual shifting wins
- **WHEN** the rider turns the workout's ERG switch off, so gears are in use
- **THEN** the pair's label reads like "Gear 12/24" and + shifts up one gear

#### Scenario: Changing ERG target
- **WHEN** the rider turns the workout's ERG switch back on
- **THEN** the trainer receives the block's target and the pair's label reads like "Intensity +0 %"

#### Scenario: Workout intensity
- **WHEN** a workout is in progress on a controllable trainer with ERG on
- **THEN** the pair's label reads like "Intensity +5 %" and + raises the intensity by 5 %

#### Scenario: Simulated trainer
- **WHEN** a ride uses the simulated trainer
- **THEN** a pair labelled "Your effort" changes the simulated cadence by 5 rpm, separate from the trainer-side pair, and the Up and Down keycaps sit on that row

#### Scenario: Power meter only
- **WHEN** a free ride runs on a power-only source
- **THEN** the trainer-side pair is not shown

#### Scenario: Trainer status in the card
- **WHEN** a ride starts with no trainer connected
- **THEN** the action card's first line reads "Not connected" beside the Reconnect button, and no other card shows the trainer

### Requirement: Chart strip
The bottom of the HUD SHALL show a chart: during a workout, every block in its power-zone colour with an FTP reference line, the current position and live power drawn over it; otherwise, the last 10 minutes of power in zone colours. When heart rate is present, both charts SHALL also draw it as a line on its own bpm scale, with the scale's range labelled (50 % to 100 % of the profile's max heart rate, or 60–200 bpm when it is unset).

#### Scenario: Workout chart
- **WHEN** a workout is in progress
- **THEN** the chart shows all blocks coloured by zone, the FTP line labelled with the rider's FTP, and the rider's power so far

#### Scenario: Heart rate on the power strip
- **WHEN** a free ride is in progress with a heart rate strap and a max heart rate of 190 bpm
- **THEN** the last 10 minutes strip shows the heart rate line and the label "HR 95–190 bpm"

#### Scenario: No heart rate
- **WHEN** no heart rate source is connected
- **THEN** neither chart draws a heart rate line or range label

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context and hide it when there is no context. In a workout its first line SHALL give the current block, the time left in it and its target, and a smaller second line the next block with its target in watts. On a route it SHALL show the route progress beside the profile, and SHALL NOT repeat the distance left; while the rider is on a climb, the route banner SHALL show the climb instead (see route-climbs). It SHALL show a lap card with the current lap number, its time and the best lap time, and on a route also the distance left and a small top-down map of the whole route with the rider's dot.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set at 180 W with 9:58 left and a 5-minute easy block next
- **THEN** the banner's first line reads like "Sweet spot 1 of 2 · 9:58 left · target 180 W" and its second line reads like "Next: 5:00 easy at 138 W"

#### Scenario: Last block
- **WHEN** the rider is in the last block of a workout
- **THEN** the banner's second line reads "Last block"

#### Scenario: Grade on a route
- **WHEN** the rider is on a 7.5 % section of a route, not on a climb
- **THEN** the lap card shows the grade readout with "7.5 %", and the banner shows the route progress beside the whole-route elevation profile with no grade, altitude or distance left in it

#### Scenario: No context
- **WHEN** an indoor free ride without a route or workout has started
- **THEN** no banner is shown

#### Scenario: Minimap
- **WHEN** the rider is 12 km into a 40 km route
- **THEN** the lap card shows 28 km left and the minimap shows the route's shape with the rider's dot at that point

#### Scenario: Compact window
- **WHEN** the window is compact
- **THEN** the lap card and the minimap stay visible, and so does the grade readout when the ride shows it

### Requirement: Grade readout
In a free ride or a route ride, but not during a workout, the lap card SHALL show the grade under its other lines: an up arrow when the grade rounded to 0.1 % is above zero, a down arrow when below, no arrow at 0.0 %, then the grade without its sign. Arrow and number SHALL share a steepness colour: blue under −1 %, green under 3 %, yellow under 6 %, orange under 9 %, red from 9 %. A smaller line under them SHALL give the altitude and the elevation climbed so far, like "159 m · ⛰ 5 m".

#### Scenario: Steep climb
- **WHEN** the rider is on an 8.9 % ramp at 159 m altitude, having climbed 5 m since the start of the route
- **THEN** the lap card shows, under the distance left, a red up arrow and "8.9 %" in red, and the line under it reads "159 m", then the climbed mark and "5 m"

#### Scenario: Gentle descent
- **WHEN** the road falls at 0.1 %
- **THEN** the readout shows a green down arrow and "0.1 %" in green, with no minus sign

#### Scenario: Real descent
- **WHEN** the road falls at 6 %
- **THEN** the readout shows a blue down arrow and "6.0 %" in blue

#### Scenario: Flat road
- **WHEN** the grade rounds to 0.0 %
- **THEN** the readout shows "0.0 %" in green with no arrow

#### Scenario: Climbed only goes up
- **WHEN** the rider descends after climbing 420 m of the route
- **THEN** the climbed value stays at 420 m while the altitude falls

#### Scenario: Free ride without a route
- **WHEN** a free ride without a chosen route is in progress on the generated rolling road
- **THEN** the lap card shows the readout for that road under the lap times, with a positive altitude

#### Scenario: Workout
- **WHEN** a workout is in progress, on a route or not
- **THEN** the lap card shows no grade readout

#### Scenario: Readable colours
- **WHEN** the readout is shown in any steepness colour
- **THEN** its text keeps at least 4.5:1 contrast against the lap card panel

#### Scenario: Small windows
- **WHEN** a route ride is shown in an 800×480 window, or 593×356 logical
- **THEN** the lap card, with the readout and its altitude line, lies inside the window and does not overlap the chart or the controls

### Requirement: Readable over the 3D world
In free rides, HUD panels SHALL sit on translucent dark navy backgrounds without outline borders, so their text stays readable over any sky, snow or ground. HUD numbers SHALL use the display face, and HUD text SHALL keep at least 4.5:1 contrast against its panel.

#### Scenario: Bright sky
- **WHEN** the free ride camera faces a bright sky
- **THEN** the HUD numbers remain readable on their panel backgrounds

#### Scenario: Snow
- **WHEN** the rider rides through a snowy area at noon
- **THEN** every HUD panel stays visibly darker than the scene behind it, and no panel has an outline

### Requirement: Ride state prompts
The HUD banner SHALL say "Start pedalling to begin" before the ride starts, "Paused · Start pedalling to resume" while auto-paused, and "Your power meter went quiet" whenever the trainer or power meter is disconnected or quiet, in place of the pedalling prompts. Otherwise the banner shows its usual context.

#### Scenario: Waiting for the first stroke
- **WHEN** a workout ride screen opens and the rider has not pedalled yet
- **THEN** the banner reads "Start pedalling to begin" and there is no Start button

#### Scenario: Data stops
- **WHEN** the power meter goes quiet during a ride
- **THEN** the banner reads "Your power meter went quiet", not "Start pedalling"

#### Scenario: Back to the context
- **WHEN** the rider resumes pedalling after an auto-pause on a route
- **THEN** the banner shows the route progress again

### Requirement: On feel shown on the HUD
During a workout block ridden on feel or a free ride block, the metrics card SHALL show a clear "On feel" badge in place of a watt target, so the rider knows the trainer has let go and to ride by effort on their gears. The badge SHALL go away when the block ends.

#### Scenario: Short sprint
- **WHEN** a 30 s block at 150 % FTP starts
- **THEN** the metrics card shows "On feel" and no target watts until the next block starts, and the gear is shown

#### Scenario: Free ride block
- **WHEN** a free ride block starts in a workout
- **THEN** the metrics card shows "On feel" and no target watts until the next block starts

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

### Requirement: Zone-coloured power
The power tile SHALL be coloured by the power zone of the current power (as % of FTP), using the same zone colours as the workout chart and the power strip. A thin zone gauge under the power number SHALL show all zones, with a marker at the current power. When the zone changes, the colour SHALL cross-fade rather than snap.

#### Scenario: Threshold effort
- **WHEN** a rider with a 200 W FTP rides at 200 W
- **THEN** the power tile uses the threshold zone colour and the gauge marker sits in the threshold zone

#### Scenario: Easing off
- **WHEN** power falls from 260 W to 120 W with a 200 W FTP
- **THEN** the tile cross-fades from the anaerobic zone colour to the easy zone colour within about 0.3 s

#### Scenario: Not pedalling
- **WHEN** no power value is present
- **THEN** the power tile shows "–" in its neutral navy colour, and the gauge shows no marker

### Requirement: Icon-labelled metric cells
Speed, cadence, heart rate, elapsed time and distance SHALL each appear in a compact cell beside the power tile, in the same bar. Each cell SHALL show an icon, the number and a small unit. Heart rate SHALL use a red accent and the other cells the text colour. The bar SHALL be one panel at the top centre of the HUD.

#### Scenario: Reading cadence
- **WHEN** the rider pedals at 92 rpm
- **THEN** the cadence cell shows its icon, "92" and "rpm", in the same bar as power

#### Scenario: Heart rate arrives
- **WHEN** the first heart rate value arrives during a ride
- **THEN** a heart rate cell fades in with the heart icon in red, instead of appearing in a single frame

### Requirement: Workout block progress bar
During a workout, the context banner SHALL sit directly under the metrics bar. It SHALL show the current block as a progress bar filled in that block's zone colour, with the block's name, its target and its time left, and the next block on a smaller line. The bar's fill SHALL show how much of the block has passed.

#### Scenario: Mid-block
- **WHEN** the rider is 3 minutes into a 10-minute sweet spot block at 180 W
- **THEN** the banner bar is about 30 % filled in that block's zone colour and reads like "Sweet spot 1 of 2 · 7:00 left · target 180 W"

### Requirement: Visible block change
When a workout enters a new block, the banner SHALL make the change visible: the new block's text SHALL slide in, and the bar SHALL flash briefly in the new zone's colour. The existing 3-2-1 countdown pulse before the change SHALL stay.

#### Scenario: Into a hard block
- **WHEN** an easy block ends and a VO2max block starts
- **THEN** the banner text slides to the new block and the bar flashes once in the VO2max zone colour, then settles into its progress fill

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
