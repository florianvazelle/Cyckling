extends RefCounted


func _ride(seconds: int, with_hr: bool) -> Dictionary:
	var ride := RideRecorder.new_ride(1764612300, 250)  # 2025-12-01T18:05:00Z
	for t in seconds:
		RideRecorder.append_sample(ride, {"t": t, "power": 200, "cadence": 90, "speed": 9.0, "hr": 140 if with_hr else null})
	ride.elapsed = seconds
	RideMetrics.finalize(ride)
	return ride


func test_crc_known_vector(t) -> void:
	t.check(FitWriter.crc16("123456789".to_ascii_buffer()) == 0xBB3D, "CRC-16/ARC check value")


func test_header_and_file_crc(t) -> void:
	var bytes := FitWriter.encode(_ride(120, true))
	t.check(bytes[0] == 14, "14-byte header")
	t.check(bytes.slice(8, 12).get_string_from_ascii() == ".FIT", ".FIT signature")
	t.check(bytes.decode_u32(4) == bytes.size() - 16, "data size excludes header and CRC")
	t.check(bytes.decode_u16(12) == FitWriter.crc16(bytes.slice(0, 12)), "header CRC")
	t.check(FitWriter.crc16(bytes) == 0, "file CRC")


func test_hr_field_left_out_when_absent(t) -> void:
	var with_hr := FitWriter.encode(_ride(60, true))
	var without_hr := FitWriter.encode(_ride(60, false))
	# 60 records x 1 byte + 3 bytes for the field in the record definition.
	t.check(with_hr.size() - without_hr.size() == 63, "heart rate field only when present, diff %d" % (with_hr.size() - without_hr.size()))


func test_file_name_uses_local_time(t) -> void:
	# 2026-12-01 17:05 UTC with a +60 min bias is 18:05 local.
	var name := ActivityExport.file_name(1796144700, 60)
	t.check(name == "ride-2026-12-01-1805.fit", "got " + name)
