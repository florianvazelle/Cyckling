class_name WorkoutImport
## Reads workout files from other apps (.zwo, .erg, .mrc, .fit) into blocks {duration (s), from, to (% FTP)}.

const EXTENSIONS := ["zwo", "erg", "mrc", "fit"]
## Middle of each FIT power zone 1-7, in % FTP.
const FIT_ZONES := [50.0, 65.0, 83.0, 98.0, 113.0, 135.0, 160.0]
const FIT_POWER_TARGETS := [4, 7, 8, 9, 10]  # power, power_3s, power_10s, power_30s, power_lap
const FIT_REPEAT_UNTIL := [7, 8, 9, 10, 11, 12, 13, 17, 18]  # repeats ending on a condition, not a count
const FIT_NO_TIME_BLOCK := 300


## Returns {ok, name, segments, notes (Array of lines), message (why it failed)}.
static func parse(file_name: String, bytes: PackedByteArray, ftp: int) -> Dictionary:
	var result := {"ok": false, "name": file_name.get_basename(), "segments": [], "notes": [], "message": ""}
	var extension := file_name.get_extension().to_lower()
	if extension not in EXTENSIONS:
		result.message = TranslationServer.translate("This file type can't be imported. Use a .zwo, .erg, .mrc or .fit file.")
		return result
	match extension:
		"zwo": _zwo(bytes, result)
		"fit": _fit(bytes, ftp, result)
		_: _erg(bytes.get_string_from_utf8(), extension, ftp, result)
	result.segments = result.segments.filter(func(s): return s.duration > 0)
	if result.message == "" and result.segments.is_empty():
		result.message = TranslationServer.translate("This file has no timed steps to ride.")
	result.ok = result.message == ""
	return result


static func _block(duration: float, from: float, to: float) -> Dictionary:
	return {"duration": roundi(duration), "from": from, "to": to}


static func _note(result: Dictionary, text: String) -> void:
	if text not in result.notes:
		result.notes.append(text)


static func _zwo(bytes: PackedByteArray, result: Dictionary) -> void:
	var xml := XMLParser.new()
	if bytes.is_empty() or xml.open_buffer(bytes) != OK:
		result.message = TranslationServer.translate("This file is damaged and can't be read.")
		return
	var out: Array = result.segments
	var in_name := false
	while xml.read() == OK:
		if xml.get_node_type() == XMLParser.NODE_TEXT and in_name:
			if xml.get_node_data().strip_edges() != "":
				result.name = xml.get_node_data().strip_edges()
			in_name = false
			continue
		if xml.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		var a := func(key: String, fallback: float) -> float:
			return xml.get_named_attribute_value_safe(key).to_float() if xml.has_attribute(key) else fallback
		var duration: float = a.call("Duration", 0.0)
		match xml.get_node_name().to_lower():
			"name": in_name = true
			"warmup", "cooldown", "ramp":
				out.append(_block(duration, a.call("PowerLow", 0.5) * 100, a.call("PowerHigh", 0.5) * 100))
			"steadystate":
				var power: float = a.call("Power", (a.call("PowerLow", 0.5) + a.call("PowerHigh", 0.5)) / 2.0) * 100
				out.append(_block(duration, power, power))
			"intervalst":
				var on: float = a.call("OnPower", a.call("PowerOnLow", 1.0)) * 100
				var off: float = a.call("OffPower", a.call("PowerOffLow", 0.5)) * 100
				for i in clampi(int(a.call("Repeat", 1.0)), 1, 100):
					out.append(_block(a.call("OnDuration", 0.0), on, on))
					out.append(_block(a.call("OffDuration", 0.0), off, off))
			"freeride": out.append(_block(duration, 50.0, 50.0).merged({"free": true}))  # counts as 50 % in graph and TSS
			"maxeffort": out.append(_block(duration, 150.0, 150.0))
			_:
				if xml.has_attribute("Duration"):
					_note(result, TranslationServer.translate("Some parts of the file were left out."))


## .erg (watts) and .mrc (% FTP): a header, then [COURSE DATA] lines of "minutes value".
static func _erg(text: String, extension: String, ftp: int, result: Dictionary) -> void:
	var percent := extension == "mrc"
	var file_ftp := 0.0
	var points := []
	var in_data := false
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		var upper := line.to_upper()
		if upper.begins_with("["):
			in_data = upper.begins_with("[COURSE DATA")
		elif in_data:
			var parts := line.replace("\t", " ").split_floats(" ", false)
			if parts.size() >= 2:
				points.append(Vector2(parts[0], parts[1]))
		elif upper.begins_with("FTP") and "=" in line:
			file_ftp = line.get_slice("=", 1).to_float()
		elif upper.begins_with("DESCRIPTION") and "=" in line and line.get_slice("=", 1).strip_edges() != "":
			result.name = line.get_slice("=", 1).strip_edges()
		elif upper.begins_with("MINUTES"):
			percent = "PERCENT" in upper
	var scale := 1.0
	if not percent:
		if file_ftp <= 0:
			file_ftp = ftp
			_note(result, TranslationServer.translate("Watts were converted with your FTP of %d W.") % ftp)
		scale = 100.0 / file_ftp
	for i in range(1, points.size()):
		var duration: float = (points[i].x - points[i - 1].x) * 60.0
		if duration > 0:  # equal minutes mark a vertical step, not a block
			result.segments.append(_block(duration, points[i - 1].y * scale, points[i].y * scale))


## Minimal FIT workout reader: only workout (26) name and workout_step (27) messages are kept.
static func _fit(bytes: PackedByteArray, ftp: int, result: Dictionary) -> void:
	var damaged := TranslationServer.translate("This file is damaged and can't be read.")
	if bytes.size() < 14 or bytes.slice(8, 12).get_string_from_ascii() != ".FIT":
		result.message = damaged
		return
	var header_size := bytes[0]
	var end := header_size + bytes.decode_u32(4)
	if header_size < 12 or end + 2 > bytes.size() or FitWriter.crc16(bytes.slice(0, end + 2)) != 0:
		result.message = damaged
		return
	var defs := {}
	var steps := []
	var pos := header_size
	while pos < end:
		var h := bytes[pos]
		pos += 1
		if h & 0x80 == 0 and h & 0x40:  # definition
			if pos + 5 > end:
				break
			var big := bytes[pos + 1] == 1
			var def := {"global": _uint(bytes, pos + 2, 2, big), "big": big, "fields": [], "skip": 0}
			var count := bytes[pos + 4]
			pos += 5
			if pos + count * 3 + 1 > end:
				break
			for i in count:
				def.fields.append([bytes[pos], bytes[pos + 1], bytes[pos + 2] & 0x1F])
				pos += 3
			if h & 0x20:  # developer fields: skipped by size
				for i in bytes[pos]:
					def.skip += bytes[pos + 2 + i * 3]
				pos += 1 + bytes[pos] * 3
				if pos > end:
					break
			defs[h & 0x0F] = def
			continue
		var local := (h >> 5) & 0x03 if h & 0x80 else h & 0x0F  # compressed-timestamp headers carry the type in bits 5-6
		if not defs.has(local):
			result.message = damaged
			return
		var def: Dictionary = defs[local]
		if pos + def.fields.reduce(func(n, f): return n + f[1], 0) + def.skip > end:
			result.message = damaged
			return
		var values := {}
		for f in def.fields:
			if f[2] == 0x07:
				values[f[0]] = bytes.slice(pos, pos + f[1]).get_string_from_utf8()
			elif f[1] in [1, 2, 4]:
				values[f[0]] = _uint(bytes, pos, f[1], def.big)
			pos += f[1]
		pos += def.skip
		if def.global == 26 and values.get(8, "") is String and values.get(8, "") != "":
			result.name = values[8]
		elif def.global == 27:
			steps.append(values)
	_fit_steps(steps, ftp, result)


static func _fit_steps(steps: Array, ftp: int, result: Dictionary) -> void:
	var out: Array = result.segments
	var starts := []  # index in out where each step's blocks begin
	for step in steps:
		starts.append(out.size())
		var duration_type: int = step.get(1, 0)
		var value: int = step.get(2, 0xFFFFFFFF)
		if duration_type == 6:  # repeat steps value..this one, target_value times in total
			var from: int = starts[value] if value < starts.size() else out.size()
			var chunk := out.slice(from)
			for i in clampi(int(step.get(4, 1)), 1, 100) - 1:
				out.append_array(chunk.map(func(s): return s.duplicate()))
			continue
		if duration_type in FIT_REPEAT_UNTIL:
			_note(result, TranslationServer.translate("Some parts of the file were left out."))
			continue
		var seconds := value / 1000.0
		if duration_type not in [0, 31] or value == 0xFFFFFFFF:  # lap press, distance, heart rate...
			seconds = FIT_NO_TIME_BLOCK
			_note(result, TranslationServer.translate("Some steps had no time and were given a 5-minute length."))
		var pct := 50.0
		var low: int = step.get(5, 0)
		var high: int = step.get(6, 0)
		var zone: int = step.get(4, 0)
		if step.get(3, -1) in FIT_POWER_TARGETS and low > 0 and low != 0xFFFFFFFF:
			high = low if high == 0 or high == 0xFFFFFFFF else high
			pct = (_fit_pct(low, ftp) + _fit_pct(high, ftp)) / 2.0
		elif step.get(3, -1) in FIT_POWER_TARGETS and zone >= 1 and zone <= 7:
			pct = FIT_ZONES[zone - 1]
		else:
			_note(result, TranslationServer.translate("Some steps had no power target and are ridden at 50 % FTP."))
		out.append(_block(seconds, pct, pct))


## Custom power: up to 1000 is % FTP, above is watts + 1000.
static func _fit_pct(value: int, ftp: int) -> float:
	return float(value) if value <= 1000 else (value - 1000) * 100.0 / ftp


static func _uint(bytes: PackedByteArray, pos: int, size: int, big: bool) -> int:
	var v := 0
	for i in size:
		v |= bytes[pos + (size - 1 - i if big else i)] << (8 * i)
	return v
