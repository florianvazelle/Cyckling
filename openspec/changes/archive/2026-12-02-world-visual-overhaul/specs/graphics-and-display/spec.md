# Spec Delta

## MODIFIED Requirements

### Requirement: Graphics presets
The profile screen SHALL offer graphics presets Low, Medium and High as chips in a "Graphics & display" card, stored on the device. A higher preset SHALL render the 3D world at a higher resolution, with more scenery and grass, a longer view distance, longer-range detail and sun shadows (none on Low). A change SHALL take effect in the next ride and for the current ride's resolution at once.

#### Scenario: Choosing Low
- **WHEN** the rider picks Low and starts a ride
- **THEN** the world renders at a lower resolution with less scenery than on High, and Low is still chosen after a restart

#### Scenario: Shadows by preset
- **WHEN** the rider rides the same stretch on Low and then on High
- **THEN** only the High ride shows sun shadows of trees on the road, and both show the sky, clouds and textured scenery

## ADDED Requirements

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
