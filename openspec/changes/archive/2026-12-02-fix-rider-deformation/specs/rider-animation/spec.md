# Spec Delta

## ADDED Requirements

### Requirement: Clean body deformation
In every rider clip (pedalling seated and standing, coasting, foot down, arm up), the rider's body SHALL bend at its joints without tearing or turning inside out. In any frame, at most 0.5 % of the body's faces SHALL face the opposite way from how their bone carries them (only inside a joint's fold). No edge SHALL stretch past 2.2 times its rest length. Only the leg on a joint's own side SHALL move that joint's skin.

#### Scenario: Pedalling seated
- **WHEN** the rider pedals through a full crank turn in the saddle
- **THEN** the shoulders, hips, knees and ankles stay smooth: no edge stretches past 2.2 times its rest length, and no more than 0.5 % of faces turn inside out in any frame

#### Scenario: Out of the saddle and foot down
- **WHEN** the rider stands to pedal, or stops with a foot down
- **THEN** each thigh moves only its own side of the hips and shorts, and the other leg's skin stays where it was

#### Scenario: Arm raised
- **WHEN** the rider raises an arm on a success moment
- **THEN** the shoulder of the raised arm stays smooth: no edge stretches past 2.2 times its rest length, and no more than 0.5 % of faces turn inside out in any frame

### Requirement: Mirrored arms on the bars
With both hands on the bars, the left and right arms SHALL hold mirror poses. Neither upper arm SHALL twist about its own length more than 15° further than the other.

#### Scenario: Hands on the bars
- **WHEN** the rider pedals with both hands on the bars
- **THEN** the left and right upper arms twist by the same amount, within 15°, and the elbows point the same way out and back
