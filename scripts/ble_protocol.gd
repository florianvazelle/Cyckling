class_name BleProtocol
## Byte-level decoding and encoding for the Bluetooth SIG FTMS, Cycling Power and Heart Rate profiles.
## UUIDs are 16-bit, written as lowercase hex strings.

const FTMS := "1826"
const INDOOR_BIKE_DATA := "2ad2"
const CONTROL_POINT := "2ad9"
const FITNESS_MACHINE_STATUS := "2ada"
const CYCLING_POWER := "1818"
const POWER_MEASUREMENT := "2a63"
const HEART_RATE := "180d"
const HR_MEASUREMENT := "2a37"

const OP_REQUEST_CONTROL := 0x00
const OP_RESISTANCE := 0x04
const OP_TARGET_POWER := 0x05
const OP_START := 0x07
const OP_SIMULATION := 0x11
const OP_SPIN_DOWN := 0x13
const OP_RESPONSE := 0x80
const RESULT_SUCCESS := 0x01
const RESULT_NOT_SUPPORTED := 0x02
## Fitness Machine Status ops: spin-down status (value 1 requested, 2 success, 3 error, 4 stop pedalling).
const STATUS_SPIN_DOWN := 0x14
const STATUS_CONTROL_LOST := 0xFF

const MAX_TRAINER_GRADE := 20.0
const MIN_TRAINER_GRADE := -10.0
const ERG_RAMP_SECONDS := 6.0


## FTMS Indoor Bike Data. Returns the fields present among speed (m/s), cadence, power, hr.
static func parse_indoor_bike_data(b: PackedByteArray) -> Dictionary:
	var out := {}
	if b.size() < 2:
		return out
	var flags := b.decode_u16(0)
	var i := 2
	# [flag bit, size in bytes, field]; bit 0 is inverted: "More Data" clear means speed is present.
	for field in [[0, 2, "speed"], [1, 2, ""], [2, 2, "cadence"], [3, 2, ""], [4, 3, ""], [5, 2, ""],
			[6, 2, "power"], [7, 2, ""], [8, 5, ""], [9, 1, "hr"]]:
		var present: bool = (flags & (1 << field[0]) == 0) if field[0] == 0 else (flags & (1 << field[0]) != 0)
		if not present:
			continue
		if i + field[1] > b.size():
			return out  # truncated packet: keep what was complete
		match field[2]:
			"speed": out.speed = b.decode_u16(i) / 100.0 / 3.6
			"cadence": out.cadence = b.decode_u16(i) / 2.0
			"power": out.power = b.decode_s16(i)
			"hr": out.hr = b[i]
		i += field[1]
	return out


## Cycling Power Measurement. Returns power and, when present, cumulative crank revolutions and event time.
static func parse_power_measurement(b: PackedByteArray) -> Dictionary:
	if b.size() < 4:
		return {}
	var flags := b.decode_u16(0)
	var out := {"power": b.decode_s16(2)}
	var i := 4
	if flags & 1:
		i += 1  # pedal power balance
	if flags & 4:
		i += 2  # accumulated torque
	if flags & 16:
		i += 6  # wheel revolutions
	if flags & 32 and i + 4 <= b.size():
		out.crank_revs = b.decode_u16(i)
		out.crank_time = b.decode_u16(i + 2)
	return out


## Cadence from two crank readings (time in 1/1024 s, both counters wrap at 65536); null if no new event.
static func crank_cadence(prev: Dictionary, cur: Dictionary) -> Variant:
	if not prev.has("crank_revs") or not cur.has("crank_revs"):
		return null
	var revs: int = (cur.crank_revs - prev.crank_revs) & 0xFFFF
	var ticks: int = (cur.crank_time - prev.crank_time) & 0xFFFF
	if ticks == 0:
		return null
	return revs / (ticks / 1024.0) * 60.0


static func parse_heart_rate(b: PackedByteArray) -> Variant:
	if b.size() < 2:
		return null
	if b[0] & 1:
		return b.decode_u16(1) if b.size() >= 3 else null
	return b[1]


## Control point response: {op, success, result, params}, or {} when the packet is not a response.
## A spin-down reply's params are the target speed low and high, uint16 in 0.01 km/h.
static func parse_control_response(b: PackedByteArray) -> Dictionary:
	if b.size() < 3 or b[0] != OP_RESPONSE:
		return {}
	return {"op": b[1], "success": b[2] == RESULT_SUCCESS, "result": b[2], "params": b.slice(3)}


## Fitness Machine Status: {op, value} (value is the first parameter byte, or -1), or {} when empty.
static func parse_machine_status(b: PackedByteArray) -> Dictionary:
	if b.is_empty():
		return {}
	return {"op": b[0], "value": b[1] if b.size() > 1 else -1}


## Starts a spin-down calibration.
static func spin_down() -> PackedByteArray:
	return PackedByteArray([OP_SPIN_DOWN, 0x01])


static func request_control() -> PackedByteArray:
	return PackedByteArray([OP_REQUEST_CONTROL])


static func start() -> PackedByteArray:
	return PackedByteArray([OP_START])


static func target_power(watts: int) -> PackedByteArray:
	var b := PackedByteArray([OP_TARGET_POWER, 0, 0])
	b.encode_s16(1, clampi(watts, 0, 4000))
	return b


## Level in percent. FTMS 1.0 sends UINT8 with 0.1 resolution, so 0-100 % maps to 0.0-10.0.
static func resistance_level(percent: int) -> PackedByteArray:
	return PackedByteArray([OP_RESISTANCE, clampi(percent, 0, 100)])


static func simulation(grade_pct: float, wind_mps := 0.0, crr := 0.004, cw := 0.51) -> PackedByteArray:
	var b := PackedByteArray([OP_SIMULATION, 0, 0, 0, 0, 0, 0])
	b.encode_s16(1, clampi(roundi(wind_mps * 1000.0), -32768, 32767))
	b.encode_s16(3, roundi(grade_pct * 100.0))
	b[5] = clampi(roundi(crr * 10000.0), 0, 255)
	b[6] = clampi(roundi(cw * 100.0), 0, 255)
	return b


## Grade sent to the trainer: road grade times difficulty (0..1) times rider mass over the mass the trainer
## assumes, clamped to -10 % and max_grade.
static func trainer_grade(road_grade_pct: float, difficulty: float, max_grade := MAX_TRAINER_GRADE, mass_ratio := 1.0) -> float:
	return clampf(road_grade_pct * difficulty * mass_ratio, MIN_TRAINER_GRADE, max_grade)


## ERG target factor after starting from standstill: 50 % rising linearly to 100 % over 6 s.
static func erg_ramp_factor(seconds_pedalling: float) -> float:
	return 0.5 + 0.5 * clampf(seconds_pedalling / ERG_RAMP_SECONDS, 0.0, 1.0)
