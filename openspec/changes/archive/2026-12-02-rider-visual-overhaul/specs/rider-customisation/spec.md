# Spec Delta

## ADDED Requirements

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
