# route-sprints Specification

## Purpose

Places intermediate sprints at random on a free ride along a route, and lets the rider race a rival to each sprint line for a time, power numbers and a personal best per sprint length.

## Requirements

### Requirement: Random sprints on a route ride
When a free ride on a route starts, the system SHALL place one sprint per full 5 km of route (at most 5) at random, each 200, 300 or 500 m long. A sprint SHALL NOT start before 1 km, SHALL end at least 500 m before the finish, SHALL NOT overlap a climb, and SHALL be at least 1 km from the next sprint. Sprints that do not fit SHALL be dropped. The indoor generated road and workouts SHALL have no sprints.

#### Scenario: Long flat route
- **WHEN** a free ride starts on a flat 23 km route
- **THEN** it has 4 sprints, each 200, 300 or 500 m long, starting after 1 km, ending before 22.5 km, at least 1 km apart

#### Scenario: Short route
- **WHEN** a free ride starts on a 4 km route
- **THEN** it has no sprints and no sprint card is ever shown

#### Scenario: Climbs avoided
- **WHEN** a route has a climb from 6 km to 9 km
- **THEN** no sprint overlaps 6–9 km

#### Scenario: Different each ride
- **WHEN** the same route is ridden twice
- **THEN** the sprints are usually in different places

#### Scenario: Workout or indoor ride
- **WHEN** the rider does a workout or an indoor free ride without a route
- **THEN** no sprint is placed

### Requirement: Same sprints after a crash
A ride continued after a crash or reload SHALL keep the sprints it had when it started.

#### Scenario: Reload mid-ride
- **WHEN** the app reloads 8 km into a route ride whose next sprint was at 12 km and the ride is continued
- **THEN** the next sprint is still at 12 km

### Requirement: Sprint announce
From 500 m before a sprint start, the HUD SHALL say a sprint is coming, with its length and the distance to its start.

#### Scenario: Approaching
- **WHEN** the rider is 320 m before the start of a 300 m sprint
- **THEN** the HUD shows a 300 m sprint starting in about 320 m

### Requirement: Sprint card
While the rider is between a sprint's start and its line, the HUD SHALL show a sprint card with the distance to the line, the time since the start and the gap to the rival in metres, saying who is ahead.

#### Scenario: Halfway
- **WHEN** the rider is 150 m into a 300 m sprint after 11 s, 6 m behind the rival
- **THEN** the sprint card shows 150 m to go, 0:11 and the rival 6 m ahead

### Requirement: Rival
At a sprint start the system SHALL start a rival level with the rider and at the rider's speed, riding the sprint at 150 % of the rider's FTP with the same road physics and the rider's mass. The rival SHALL be drawn in the world as a see-through rider during the sprint and SHALL go away at the line. The rival SHALL stop while the ride is paused.

#### Scenario: Rider holds 150 % FTP
- **WHEN** the rider's FTP is 250 W and the rider holds 375 W from the start, at the rival's speed
- **THEN** the rider and the rival stay within a few metres of each other to the line

#### Scenario: Rider ignores the sprint
- **WHEN** the rider rides a sprint at 150 W with an FTP of 250 W
- **THEN** the rival pulls ahead and wins

#### Scenario: Paused in a sprint
- **WHEN** the ride is paused during a sprint
- **THEN** the rival does not move until the ride resumes

### Requirement: Sprint result
When the rider crosses a sprint line, the HUD SHALL show a result card for about 10 seconds with the sprint time, the average and peak power over the sprint, whether the rider or the rival won and by how many seconds, and the rider's best time for that sprint length. Paused time SHALL NOT count.

#### Scenario: Beat the rival
- **WHEN** the rider finishes a 300 m sprint in 0:21 averaging 610 W with a peak of 820 W, and the rival crossed 0:00.8 later
- **THEN** the result card shows 0:21, 610 W average, 820 W peak and that the rider won by 0.8 s

#### Scenario: Lost to the rival
- **WHEN** the rival crossed the line 3.2 s before the rider
- **THEN** the result card says the rival won by 3.2 s

### Requirement: Best time per sprint length
The system SHALL keep the rider's best time for each sprint length (200, 300 and 500 m) on the device across launches, on any route. A faster time SHALL become the new best and be marked "new best!". A sprint the rider joined part way (for example after a crash) SHALL NOT count for a best.

#### Scenario: First 500 m sprint
- **WHEN** the rider finishes a first ever 500 m sprint in 0:38
- **THEN** the result card marks 0:38 as a new best, and the next 500 m sprint on any route shows "best 0:38"

#### Scenario: Slower than best
- **WHEN** the best for 200 m is 0:14 and the rider finishes one in 0:17
- **THEN** the result card shows 0:17 and "best 0:14", and the best stays 0:14

#### Scenario: Joined part way
- **WHEN** a ride is continued after a crash in the middle of a sprint
- **THEN** that sprint shows no result marked as a best and the stored best does not change
