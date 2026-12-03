# TODO

Ideas and UI/UX lessons gathered on 2026-12-01 from the guides (https://tourdupain.app/guides) and blog (https://tourdupain.app/blog) of Tour du Pain: 35 pages read and 165 screenshots reviewed. Online features (accounts, clubs, voice, chat, leaderboards, tandems, Strava upload) are left out, because Cyckling is offline and has no accounts.

The UI/UX polish pass built from the lessons below is proposed in `openspec/changes/ui-ux-polish/`.

## Feature ideas

### Next (high value, fits what we have)

- [x] **Start on the first pedal strokes.** Until the rider pedals, the clock, distance and workout wait, and the screen says "Start pedalling to begin". (smart-trainer-app, power-meter-only)
- [x] **Auto-pause and auto-resume.** Pause when power and cadence stay at 0 for a few seconds, resume on pedalling. Bluetooth drops shouldn't end a ramp test. (ftp-ramp-test)
- [ ] **FTP from the ramp test.** The test ends when the rider can't hold the step (not a fixed number of steps). The result card shows the estimated FTP as 75 % of the best minute, explains how it was worked out, shows the difference from the current FTP, and has a "Use as FTP" button that is optional. (ftp-ramp-test, power-meter-only)
- [ ] **FTP nudge.** After the 2nd saved ride with the default FTP, Home shows "Your FTP is still the default" with "Ramp test (20 min)" and "Later". Later asks again after 5 rides, 3 times at most. (ftp-ramp-test)
- [ ] **Ride report screen** after every ride and from the history: 4 big numbers, a power and heart rate chart (with the workout target line), a laps table with a "Best" badge, time in zones, and "More numbers" collapsed. (strava-garmin-fit, erg-workouts)
- [x] **Ignore power spikes** over 3000 W from a glitchy source. Say "your power meter went quiet" instead of "start pedalling" when the data stops. (blog: power-meter-rides)
- [x] **Resume after a reload or crash in the same place**, keeping the workout position and the trainer, not only the samples. (updates 2.x)
- [x] **Calm reconnection.** A trainer that drops and sleeps is reconnected when it wakes, without hammering it. (updates 2.2.x)

### Riding experience

- [ ] **Climb card for route climbs**: distance and height left, climb time, the climb profile coloured by steepness. A summit card with time and personal best for that climb. (col-du-pain, blog: col-du-pain-climb)
- [ ] **Lap card and minimap**: current lap, best lap, distance left, and a small route map with the rider's dot. (all ride screenshots)
- [ ] **"Last 10 min" power strip** at the bottom in free rides, the workout chart in workouts, both with the heart rate range. (erg-workouts)
- [ ] **Contextual banner** under the HUD: "Sweet spot 1 of 2 · Next: 5:00 easy at 138 W". (erg-workouts)
- [ ] **Camera views** (V key): far, close, side, first person, back, helicopter. (windows-mac-laptop)
- [ ] **Time of day** to choose in the ride panel: morning, golden hour, night. (windows-mac-laptop)
- [ ] **Short efforts on feel**, already done; show "on feel" clearly on the HUD during the block. (erg-workouts)
- [x] **A reward loop without accounts**: something countable per 5 km (Tour du Pain uses baguettes), held back during hard efforts and shown on the report. (blog: croissants-per-ride)

### Devices

- [x] **Trainer details**: calibrate (spin-down), trainer mass, max grade (steeper roads are capped). (smart-trainer-app)
- [x] **"Show all devices"** switch for trainers that don't advertise their services. (chromebook)
- [x] **"Another app holds the trainer"** state: ride on its power, and ERG comes back when the other app lets go. (smart-trainer-app)
- [x] **Supported trainers list**: search, filter chips with counts (Tested / Should work / Power only / Not supported), grouped by brand, an expandable note per model. (trainers)
- [x] **Controllers** (Zwift Click and similar) as + and − buttons. (zwift-hub-zwift-ride)
- [x] **Wake hint**: "Wake it by turning the pedals, then pick it from the list." (smart-trainer-app)

### Workouts

- [ ] **Import .zwo / .erg / .mrc / .fit workouts** with a preview before saving. (erg-workouts)
- [ ] **Tabs**: Favourites, My imports, Library, each with a count. (updates 2.x)
- [ ] **Beginner "First …" variants** with lower targets and a gentler warm-up. (erg-workouts)
- [ ] **Race filter** (Ironman / 70.3 / TT) and triathlon sessions. (triathlon-indoor-training)

### Performance and platforms

- [x] **Graphics presets** Low / Medium / High, "Pick for this computer", an offer to drop a level below 45 fps, and an FPS counter. (windows-mac-laptop, chromebook)
- [x] **Dynamic resolution** when a ride stutters, and a paused ride that does almost no work. (updates)
- [x] **Full screen switch** in the ride settings, plus the PWA install hint. (android-tablet)
- [x] **Keyboard**: "?" lists every key, and Page Up/Down act like the arrows so a page-turner remote works from the saddle. On touch screens, key letters are hidden and every key has a button. (windows-mac-laptop)
- [x] **Demo mode**: 3 choices (free ride, a workout, a climb), the simulated trainer, 15 minutes, and an end card with the summary and the measured FPS. (demo, blog: demo-without-a-trainer)
- [x] **Ride card image**: a PNG with up to 4 chosen numbers and 3 looks, for sharing. (strava-garmin-fit, blog: ride-cards-and-strava)

## UI/UX lessons from the screenshots

1. **A warm, dark palette with one accent.** Warm dark-brown panels (not neutral grey), thin light borders, rounded corners. A single golden-orange accent is used only for the primary action on a screen ("Free ride", "Start workout", "Done", "Use as FTP"). Status uses green for connected/ready and muted text for secondary info.
2. **One focal number.** On the HUD, power is by far the largest number. Speed, cadence and heart rate are smaller tiles. Units are small suffixes, labels are tiny above, and sub-lines carry context (% FTP, W/kg, elapsed, distance).
3. **A stable HUD map.** Top centre: the metrics card. Top left: a compact control stack (pause, view, camera, settings, stop) with the ERG card (switch, − value +, "ERG holds this power"). Right: the riders list. Bottom left: the lap card and minimap. Bottom: a full-width chart strip. Contextual cards (climb, next block, turn-off) appear below the metrics card and go away.
4. **Charts in zone colours.** Workout blocks are coloured by power zone (grey, blue, green, yellow, orange, red, purple), with an "FTP 250 W" reference line, a time axis, and live power and heart rate drawn on top.
5. **List and detail for libraries.** Workouts: on the left, search, goal and length chips, dropdowns only for long lists, "Reset filters", a result count, and rows with a mini chart, length, TSS, goal and a star. On the right, a description, 4 big stats (Total time, Training load, Intensity, Peak target), the chart, a block list with legend dots, and a sticky primary "Start workout". The header says "Targets at 250 W FTP".
6. **Chips over dropdowns** when there are 8 options or fewer.
7. **Settings with a section rail** (Profile, Devices "• 2 connected", Riding, Graphics & sound), each item with a status subtitle. A device is a card with an icon, its name, a green "✓ Connected", what it supports ("ERG and simulation supported"), and Disconnect on the right. Details fold away, and a banner confirms "Your trainer is ready".
8. **Home as a floating panel over the world**: the primary CTA in the accent colour, an inline device status row ("● KICKR CORE, heart rate ›"), counts as badges (Workouts 105), small footer links, and the version in a corner.
9. **The report reads top-down**: title and date, 4 big numbers, a highlight card, a chart, laps with a "Best" badge, time in zones, collapsed extras, and actions bottom right (secondary "Share", primary "Done").
10. **Plain, honest microcopy**: "ERG holds this power", "on target", "Start pedalling to begin", "75 % of your best minute (325 W)". Errors say what to do, and status is honest ("Tested" vs "Should work"). Nothing nags: a reminder shows 3 times at most.
11. **Dialogs are cards**: a title, one line of explanation, choices as selectable rows (not radio buttons), one primary and one secondary button, and a small reassurance line ("Nothing is saved").
12. **Responsive by design**: a compact HUD on phones and short windows (the lap card and map stay), the full HUD stacked on upright tablets from 768 px, and no feature is dropped on small screens; the layout changes instead.
13. **Readable over 3D**: HUD panels sit on translucent dark backgrounds, not text outlines, so numbers stay readable over snow, sky and sunsets.

## Where Cyckling is today against these lessons

- Godot's default grey theme everywhere, with no accent and no visual hierarchy (lessons 1, 2).
- The ride screen shows all live numbers in one text line, buttons in a row, and the free ride HUD relies on text outlines (2, 3, 13).
- The workout graph has no FTP label, no time axis and no live power overlay (4).
- The workouts screen uses dropdown filters, text-only rows and a "Star/Starred" button (5, 6).
- Devices are plain text rows with no status colour, no capabilities line and no ready banner (7).
- Home is a plain button list with no device status (8).
- After a ride there's only a one-line summary, and the history shows a single line per ride (9).
- The phone and portrait layouts are untested; Android is landscape-only (12).
