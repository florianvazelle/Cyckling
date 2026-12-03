# rider-customisation Specification

## Purpose

Lets the rider personalise their cyclist and bike from a preview screen, saved on the device and used in every ride.

## Requirements

### Requirement: My rider screen
Home SHALL offer "My rider", a screen with a turning 3D preview of the rider on their bike and choices for: head (helmet styles, cycling cap, beanie, none), glasses (none or styles), jersey colour and pattern, shorts colour, shoes colour, skin tone, bike, and bike colour for the generic bike. Each choice SHALL update the preview at once. Choices SHALL use chips when there are 8 options or fewer.

#### Scenario: Pick a helmet
- **WHEN** the rider picks the aero helmet
- **THEN** the preview shows the aero helmet on the rider's head right away

### Requirement: Saved look
The look SHALL be saved on the device when the rider leaves the screen and SHALL be restored on every launch. A saved look naming an item or bike that no longer exists SHALL fall back to that item's default without losing the other choices.

#### Scenario: Look survives restart
- **GIVEN** the rider chose a red jersey and a cycling cap
- **WHEN** the app is closed and opened again
- **THEN** rides show the rider in a red jersey and a cycling cap

#### Scenario: Removed bike
- **WHEN** the saved look names a bike that is no longer bundled
- **THEN** the generic bike is used and the other choices are kept

### Requirement: Look used in rides
Every ride in the 3D world SHALL show the rider with the saved look and bike, and items SHALL follow the body: head items on the head, shoes on the feet, through pedalling, standing and celebrating.

#### Scenario: Standing with a cap
- **WHEN** a rider wearing a cap stands out of the saddle
- **THEN** the cap stays on the head through the motion

### Requirement: Detailed rider finish
The rider, every head item, glasses, shoes and the generic bike SHALL be smooth-shaded and textured in the same stylized finish as the world scenery, with natural proportions, and SHALL not show bare primitive shapes or flat-shaded facets. They SHALL not carry any real brand's logo or graphics.

#### Scenario: Close-up behind the rider
- **WHEN** the rider rides in the close-up view on a sunny morning
- **THEN** the helmet, jersey, legs, shoes and bike show smooth curved surfaces, soft shading in creases and fine surface texture, with no visible facets

#### Scenario: Preview of an item
- **WHEN** the rider picks the classic road helmet on My rider
- **THEN** the preview shows a long helmet shell with front-to-back vent channels and no brand mark

### Requirement: Recolouring keeps the finish
Choosing a jersey, shorts, shoes, skin or bike colour, or a jersey pattern, SHALL change only the colour or pattern of that surface, and SHALL keep its texture and shading. Two riders on screen SHALL keep their own colours.

#### Scenario: Red jersey with hoops
- **WHEN** the rider picks a red jersey with hoops
- **THEN** the jersey is red with lighter hoops and keeps its fabric texture, and the shorts, shoes and bike keep their own colours

#### Scenario: Rival in another colour
- **WHEN** a ride shows the rider in blue and a rival in another colour
- **THEN** each keeps its own colour and changing one does not change the other

### Requirement: Fixed helmet colourways
Each helmet SHALL show one fixed colourway: the classic road helmet in matt black, and the aero helmet in white with a blue band. Helmet colour SHALL not be a choice on My rider.

#### Scenario: Aero helmet
- **WHEN** the rider wears the aero helmet in a ride
- **THEN** the helmet is white with a blue band whatever jersey colour is chosen
