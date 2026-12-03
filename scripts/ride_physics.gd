class_name RidePhysics
## Steady-state road physics: the speed at which a given power balances rolling, gravity and air resistance.

const CRR := 0.004
const CDA := 0.32
const AIR_DENSITY := 1.225
const GRAVITY := 9.81
const MAX_SPEED := 40.0
const ROTATING_MASS := 1.5  # wheels add inertia as if this much extra mass
const MAX_RIDE_SPEED := 25.0


## Power (W) needed to hold speed v (m/s) for total mass (kg) on a grade (%).
static func resistance_power(v: float, mass: float, grade_pct := 0.0) -> float:
	var slope := atan(grade_pct / 100.0)
	return (CRR * mass * GRAVITY * cos(slope) + mass * GRAVITY * sin(slope) + 0.5 * AIR_DENSITY * CDA * v * v) * v


## Speed (m/s) where power balances resistance, by bisection; resistance only grows past its minimum.
static func steady_speed(watts: float, mass: float, grade_pct := 0.0) -> float:
	var low := 0.0
	var high := MAX_SPEED
	for i in 40:
		var v := (low + high) / 2.0
		if resistance_power(v, mass, grade_pct) < watts:
			low = v
		else:
			high = v
	return snappedf(low, 0.001)


## Speed after dt seconds: drive force P/v (v floored at 1 m/s so a standing start stays finite) minus resistance.
static func step(v: float, watts: float, mass: float, grade_pct: float, dt: float) -> float:
	var slope := atan(grade_pct / 100.0)
	var resistance := CRR * mass * GRAVITY * cos(slope) + mass * GRAVITY * sin(slope) + 0.5 * AIR_DENSITY * CDA * v * v
	var drive := maxf(watts, 0.0) / maxf(v, 1.0)
	return clampf(v + (drive - resistance) / (mass + ROTATING_MASS) * dt, 0.0, MAX_RIDE_SPEED)
