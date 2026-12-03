# graphics-and-display Specification

## Purpose

Keeps rides smooth on slow and fast computers alike, lets the rider see and choose the graphics level, and fits the app to the screen (full screen, installed web app) without accounts or network.

## Requirements

### Requirement: Graphics presets
The profile screen SHALL offer graphics presets Low, Medium and High as chips in a "Graphics & display" card, stored on the device. A higher preset SHALL render the 3D world at a higher resolution, with more scenery and grass, a longer view distance, longer-range detail and sun shadows (none on Low). A change SHALL take effect in the next ride and for the current ride's resolution at once.

#### Scenario: Choosing Low
- **WHEN** the rider picks Low and starts a ride
- **THEN** the world renders at a lower resolution with less scenery than on High, and Low is still chosen after a restart

#### Scenario: Shadows by preset
- **WHEN** the rider rides the same stretch on Low and then on High
- **THEN** only the High ride shows sun shadows of trees on the road, and both show the sky, clouds and textured scenery

### Requirement: Pick for this computer
The card SHALL offer "Pick for this computer", which chooses Low on phones, tablets and the web, Medium on integrated or software graphics, and High otherwise. On the first launch the preset SHALL be picked this way.

#### Scenario: First launch on a Chromebook browser
- **WHEN** the app starts for the first time in a web browser
- **THEN** the preset is Low

#### Scenario: Dedicated graphics card
- **WHEN** the rider presses "Pick for this computer" on a desktop with a dedicated graphics card
- **THEN** the preset becomes High

### Requirement: FPS counter
The card SHALL offer an FPS counter switch, off by default. When on, the ride HUD SHALL show the frames per second, averaged over the last second, in small muted text.

#### Scenario: Counter on
- **WHEN** the rider turns the FPS counter on and starts a ride
- **THEN** the HUD shows a value like "58 fps" that updates every second

### Requirement: Low frame rate offer
While a ride is recording on Medium or High, if the frame rate averages under 45 fps over 30 seconds, the HUD SHALL offer once per ride to drop one preset level, with "Drop to <level>" and "Keep". Choosing either SHALL close the offer for the rest of the ride.

#### Scenario: Slow laptop on High
- **WHEN** a ride on High averages 38 fps for 30 seconds
- **THEN** the HUD shows "Running at 38 fps. Drop to Medium graphics?" and "Drop to Medium" sets the preset to Medium

#### Scenario: Already Low
- **WHEN** a ride on Low runs at 30 fps
- **THEN** no offer is shown

### Requirement: Dynamic resolution
While a ride is recording, the system SHALL lower the 3D render resolution in steps when the frame rate stays under 45 fps, down to half the preset's resolution, and SHALL raise it back in steps toward the preset's resolution when the frame rate stays above 55 fps. The HUD SHALL stay at full resolution.

#### Scenario: Stutter on a climb
- **WHEN** the frame rate stays under 45 fps for 3 seconds
- **THEN** the world renders at a lower resolution and the HUD text stays sharp

#### Scenario: Recovery
- **WHEN** the frame rate then stays above 55 fps for 10 seconds
- **THEN** the resolution rises one step, never above the preset's resolution

### Requirement: Paused ride is idle
While a ride is paused or not yet started, the system SHALL limit the frame rate to 10 fps and SHALL not measure it for the offer or dynamic resolution. Resuming SHALL restore the normal frame rate.

#### Scenario: Pausing
- **WHEN** the rider pauses a ride
- **THEN** the app draws at most 10 frames per second until the ride resumes

### Requirement: Full screen switch
On desktop and the web, the card SHALL offer a full screen switch, stored on the device and applied at launch on desktop. Leaving full screen by the system (Esc in a browser, or the window manager) SHALL turn the switch off.

#### Scenario: Going full screen in Chrome
- **WHEN** the rider turns full screen on in the web app
- **THEN** the app fills the screen, and pressing Esc returns to the window with the switch off

#### Scenario: Android
- **WHEN** the profile screen opens on Android
- **THEN** no full screen switch is shown

### Requirement: Web install hint
In a web browser, when the app is not running as an installed app, Home SHALL show one muted line explaining how to install it from the browser menu, with a close button. The hint SHALL be shown on at most 3 launches, and never again once closed.

#### Scenario: Fourth visit
- **WHEN** the rider opens the web app for the fourth time without installing it
- **THEN** no install hint is shown

#### Scenario: Installed
- **WHEN** the app runs as an installed web app
- **THEN** no install hint is shown

### Requirement: World frame budget
The 3D world SHALL stay within per-preset budgets, measured on the benchmark ride at the busiest point. Low SHALL use at most 150 draw calls and 300 000 triangles, Medium at most 250 and 600 000, and High at most 350 and 1 000 000. Texture memory SHALL be at most 64 MB on every preset.

#### Scenario: Benchmark on Low
- **WHEN** the benchmark ride runs on Low through every area and a village crossing
- **THEN** the busiest frame stays within 150 draw calls and 300 000 triangles

### Requirement: Smooth in a browser
The web build on Low SHALL average at least 55 fps on the benchmark ride on an integrated-graphics laptop (Intel Iris Xe class) in Chrome at 1920×1080. A desktop build on High SHALL average at least 60 fps on a GTX 1060-class card at 1920×1080.

#### Scenario: Integrated laptop
- **WHEN** the web build runs the benchmark ride on Low in Chrome on an Iris Xe laptop at 1080p
- **THEN** the average frame rate is at least 55 fps
