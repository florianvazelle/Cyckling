class_name RideRewards
## Cookies: 1 per full 5 km, worked out from the distance so saved and recovered rides agree.

const METRES_PER_COOKIE := 5000.0
const HARD_SECONDS := 10
const HARD_FTP := 1.05


static func count(distance_m: float) -> int:
	return floori(distance_m / METRES_PER_COOKIE)


## The last 10 recorded seconds (nulls ignored) average above 105 % FTP.
static func is_hard(power: Array, ftp: int) -> bool:
	var recent := power.filter(func(p): return p != null).slice(-HARD_SECONDS)
	if recent.is_empty():
		return false
	return recent.reduce(func(a, b): return a + b, 0.0) / recent.size() > HARD_FTP * ftp


## The cookie count to announce now for a ride in progress, or 0: waits while the effort is hard.
static func due(ride: Dictionary, announced: int) -> int:
	var distances: Array = ride.get("samples", {}).get("distance", [])
	var earned := count(distances.back() if distances and distances.back() != null else 0.0)
	if earned <= announced or is_hard(ride.samples.power, int(ride.ftp)):
		return 0
	return earned
