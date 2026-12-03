class_name RideMetrics
## Summary metrics computed from a ride's one-second samples. Absent (null) values are skipped.


## Adds the ride summary and per-lap summaries to a finished ride.
static func finalize(ride: Dictionary) -> void:
	ride.summary = summary(ride.samples, ride.ftp, ride.elapsed)
	ride.lap_summaries = laps(ride)


static func summary(samples: Dictionary, ftp: int, elapsed: int) -> Dictionary:
	var power: Array = samples.power
	var moving := power.size()
	var np = normalized_power(power)
	var result := {
		"moving_time": moving, "elapsed_time": elapsed,
		"distance": samples.distance.back() if moving else 0.0,
		"avg_power": average(power), "max_power": maximum(power),
		"avg_cadence": average(samples.cadence),
		"avg_hr": average(samples.hr), "max_hr": maximum(samples.hr),
		"np": np, "if": null, "tss": null,
	}
	if np != null:
		result.if = np / ftp
		result.tss = moving * np * result.if / (ftp * 3600.0) * 100.0
	return result


## 4th root of the mean of the 30 s rolling average power to the 4th; null under 30 samples.
static func normalized_power(power: Array) -> Variant:
	if power.size() < 30:
		return null
	var window := 0.0
	var sum4 := 0.0
	for i in power.size():
		window += _num(power[i])
		if i >= 30:
			window -= _num(power[i - 30])
		if i >= 29:
			sum4 += pow(window / 30.0, 4)
	return pow(sum4 / (power.size() - 29), 0.25)


static func laps(ride: Dictionary) -> Array:
	var s: Dictionary = ride.samples
	var bounds: Array = ride.laps + [s.t.size()]
	var result := []
	for i in ride.laps.size():
		var a: int = bounds[i]
		var b: int = bounds[i + 1]
		if a >= b:
			continue
		var power: Array = s.power.slice(a, b)
		result.append({
			"start_t": int(s.t[a]),
			"end_t": int(s.t[b]) if b < s.t.size() else int(ride.elapsed),
			"moving_time": b - a,
			"distance": s.distance[b - 1] - (s.distance[a - 1] if a > 0 else 0.0),
			"avg_power": average(power), "max_power": maximum(power),
			"avg_cadence": average(s.cadence.slice(a, b)), "avg_hr": average(s.hr.slice(a, b)),
		})
	return result


static func average(values: Array) -> Variant:
	var present := values.filter(func(v): return v != null)
	if present.is_empty():
		return null
	return present.reduce(func(sum, v): return sum + v, 0.0) / present.size()


## Highest average power over any `seconds` in a row (null counts as 0); null when the ride is shorter.
static func best_average(power: Array, seconds: int) -> Variant:
	if power.size() < seconds:
		return null
	var window := 0.0
	var best := 0.0
	for i in power.size():
		window += _num(power[i])
		if i >= seconds:
			window -= _num(power[i - seconds])
		if i >= seconds - 1:
			best = maxf(best, window)
	return best / seconds


## Ramp test FTP estimate: 75 % of the best minute; 0 when not a ramp test or under 60 s of power.
static func ramp_ftp(ride: Dictionary) -> int:
	if ride.get("workout", {}).get("template") != "ramp-test":
		return 0
	var best = best_average(ride.samples.power, 60)
	return roundi(0.75 * best) if best != null else 0


static func maximum(values: Array) -> Variant:
	var present := values.filter(func(v): return v != null)
	return present.max() if not present.is_empty() else null


static func _num(value: Variant) -> float:
	return 0.0 if value == null else float(value)


## Upper bounds of the 7 Coggan power zones, in % FTP (zone 7 has none).
const ZONE_BOUNDS := [55.0, 76.0, 91.0, 106.0, 121.0, 151.0]


## Seconds spent in each of the 7 power zones; absent samples are skipped.
static func time_in_zones(power: Array, ftp: int) -> Array:
	var zones := [0, 0, 0, 0, 0, 0, 0]
	for p in power:
		if p == null:
			continue
		var pct: float = p * 100.0 / ftp
		var z := 0
		while z < ZONE_BOUNDS.size() and pct >= ZONE_BOUNDS[z]:
			z += 1
		zones[z] += 1
	return zones


## Index of the best lap: the fastest when all laps cover the same distance (within 1 %),
## otherwise the one with the highest average power. -1 with fewer than 2 laps.
static func best_lap(laps: Array) -> int:
	if laps.size() < 2:
		return -1
	var longest: float = laps.map(func(l): return l.distance).max()
	var same_distance := longest > 0.0 and laps.all(func(l): return absf(l.distance - longest) <= longest * 0.01)
	var best := 0
	for i in range(1, laps.size()):
		if same_distance:
			if laps[i].moving_time < laps[best].moving_time:
				best = i
		elif _num(laps[i].avg_power) > _num(laps[best].avg_power):
			best = i
	return best


## Per-second target watts of the workout ridden (stored in ride.workout), or [] for other rides.
## The target starts where the workout started: the samples before it have no target.
static func target_watts(ride: Dictionary) -> Array:
	if not ride.has("workout"):
		return []
	var watts := []
	watts.resize(int(ride.workout.get("start", 0)))
	for pct in WorkoutLibrary.targets_per_second(ride.workout.segments):
		watts.append(pct / 100.0 * ride.ftp)
	return watts
