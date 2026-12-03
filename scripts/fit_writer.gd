class_name FitWriter
extends RefCounted
## Minimal FIT activity encoder for a virtual cycling ride.
## Message and field numbers follow the Garmin FIT profile (Profile.xlsx).

const FIT_EPOCH := 631065600  # 1989-12-31T00:00:00Z in unix seconds
const PROFILE_VERSION := 2132

# Base types: [id, size, invalid value]
const ENUM := [0x00, 1, 0xFF]
const UINT8 := [0x02, 1, 0xFF]
const UINT16 := [0x84, 2, 0xFFFF]
const SINT32 := [0x85, 4, 0x7FFFFFFF]
const UINT32 := [0x86, 4, 0xFFFFFFFF]
const UINT32Z := [0x8C, 4, 0]
const STRING := [0x07, 0, 0]  # size comes from the value: UTF-8 bytes plus the closing zero

const CRC_TABLE := [0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401,
	0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400]

var _w := StreamPeerBuffer.new()
var _defined := {}


static func encode(ride: Dictionary) -> PackedByteArray:
	return FitWriter.new()._encode(ride)


static func crc16(bytes: PackedByteArray, crc := 0) -> int:
	for byte in bytes:
		var tmp: int = CRC_TABLE[crc & 0xF]
		crc = ((crc >> 4) & 0x0FFF) ^ tmp ^ CRC_TABLE[byte & 0xF]
		tmp = CRC_TABLE[crc & 0xF]
		crc = ((crc >> 4) & 0x0FFF) ^ tmp ^ CRC_TABLE[(byte >> 4) & 0xF]
	return crc


func _encode(ride: Dictionary) -> PackedByteArray:
	var s: Dictionary = ride.samples
	var start := int(ride.start) - FIT_EPOCH
	var end := start + int(ride.elapsed)
	var sum: Dictionary = ride.summary

	_message(0, 0, [[0, ENUM, 4], [1, UINT16, 255], [2, UINT16, 0], [3, UINT32Z, 1], [4, UINT32, start]])  # file_id
	_message(1, 23, [[253, UINT32, start], [0, UINT8, 0], [2, UINT16, 255], [4, UINT16, 0]])  # device_info: creator
	_timer_event(start, 0)

	# Pauses become timer stop/start events between the records.
	var events := []
	for p in ride.pauses:
		events.append_array([[int(p[0]), 4], [int(p[1]), 0]])
	var optional := []
	for column in [["hr", 3, UINT8, 1, 0], ["lat", 0, SINT32, 2147483648.0 / 180.0, 0], ["lon", 1, SINT32, 2147483648.0 / 180.0, 0], ["alt", 2, UINT16, 5, 500]]:
		if s[column[0]].any(func(v): return v != null):
			optional.append(column)  # columns with no value at all are left out of the file
	for i in s.t.size():
		var t := int(s.t[i])
		while not events.is_empty() and events[0][0] <= t:
			var event = events.pop_front()
			_timer_event(start + event[0], event[1])
		var fields := [[253, UINT32, start + t], [5, UINT32, _scaled(s.distance[i], 100)],
			[6, UINT16, _scaled(s.speed[i], 1000)], [7, UINT16, _scaled(s.power[i])], [4, UINT8, _scaled(s.cadence[i])]]
		for column in optional:
			fields.append([column[1], column[2], _scaled(s[column[0]][i], column[3], column[4])])
		_message(3, 20, fields)  # record
	for event in events:
		_timer_event(start + event[0], event[1])
	_timer_event(end, 4)

	var laps: Array = ride.lap_summaries
	for i in laps.size():
		var lap: Dictionary = laps[i]
		_message(4, 19, [[253, UINT32, start + lap.end_t], [2, UINT32, start + lap.start_t],  # lap
			[7, UINT32, (lap.end_t - lap.start_t) * 1000], [8, UINT32, lap.moving_time * 1000],
			[9, UINT32, _scaled(lap.distance, 100)], [19, UINT16, _scaled(lap.avg_power)], [20, UINT16, _scaled(lap.max_power)],
			[15, UINT8, _scaled(lap.avg_hr)], [17, UINT8, _scaled(lap.avg_cadence)],
			[0, ENUM, 9], [1, ENUM, 1], [254, UINT16, i]])
	_message(5, 18, [[253, UINT32, end], [2, UINT32, start], [5, ENUM, 2], [6, ENUM, 58],  # session: cycling, virtual_activity
		[7, UINT32, sum.elapsed_time * 1000], [8, UINT32, sum.moving_time * 1000], [9, UINT32, _scaled(sum.distance, 100)],
		[20, UINT16, _scaled(sum.avg_power)], [21, UINT16, _scaled(sum.max_power)], [34, UINT16, _scaled(sum.np)],
		[35, UINT16, _scaled(sum.tss, 10)], [36, UINT16, _scaled(sum.if, 1000)], [45, UINT16, int(ride.ftp)],
		[16, UINT8, _scaled(sum.avg_hr)], [17, UINT8, _scaled(sum.max_hr)], [18, UINT8, _scaled(sum.avg_cadence)],
		[25, UINT16, 0], [26, UINT16, laps.size()], [0, ENUM, 8], [1, ENUM, 1], [254, UINT16, 0]])
	var local_end: int = end + Time.get_time_zone_from_system().bias * 60
	_message(6, 34, [[253, UINT32, end], [0, UINT32, sum.moving_time * 1000], [1, UINT16, 1],  # activity
		[2, ENUM, 0], [3, ENUM, 26], [4, ENUM, 1], [5, UINT32, local_end]])
	return _finish()


## The written messages with the file header and CRCs around them.
func _finish() -> PackedByteArray:
	var header := StreamPeerBuffer.new()
	header.put_u8(14)
	header.put_u8(0x20)
	header.put_u16(PROFILE_VERSION)
	header.put_u32(_w.data_array.size())
	header.put_data(".FIT".to_ascii_buffer())
	header.put_u16(crc16(header.data_array))
	var out := header.data_array + _w.data_array
	var crc := crc16(out)
	out.append(crc & 0xFF)
	out.append(crc >> 8)
	return out


func _timer_event(timestamp: int, event_type: int) -> void:
	_message(2, 21, [[253, UINT32, timestamp], [0, ENUM, 0], [1, ENUM, event_type]])  # event: timer start(0) / stop_all(4)


## Writes a data message, preceded by its definition when the layout of that local type changed.
func _message(local: int, global: int, fields: Array) -> void:
	var layout := [global] + fields.map(func(f): return [f[0], _size(f)])
	if _defined.get(local) != layout:
		_defined[local] = layout
		_w.put_u8(0x40 | local)
		_w.put_u8(0)
		_w.put_u8(0)  # little-endian
		_w.put_u16(global)
		_w.put_u8(fields.size())
		for f in fields:
			_w.put_u8(f[0])
			_w.put_u8(_size(f))
			_w.put_u8(f[1][0])
	_w.put_u8(local)
	for f in fields:
		_put(f[1], f[2])


static func _size(field: Array) -> int:
	return field[2].to_utf8_buffer().size() + 1 if field[1] == STRING else field[1][1]


func _put(type: Array, value: Variant) -> void:
	if type == STRING:
		_w.put_data(value.to_utf8_buffer())
		_w.put_u8(0)
		return
	var v: int = type[2] if value == null else value
	if type == SINT32:
		_w.put_32(clampi(v, -0x7FFFFFFF, 0x7FFFFFFF))
		return
	if value != null and type != UINT32Z:
		v = clampi(v, 0, type[2] - 1)  # out-of-range values must not become the invalid marker
	match type[1]:
		1: _w.put_u8(v)
		2: _w.put_u16(v)
		4: _w.put_u32(v)


static func _scaled(value: Variant, scale := 1.0, offset := 0.0) -> Variant:
	return null if value == null else roundi((float(value) + offset) * scale)
