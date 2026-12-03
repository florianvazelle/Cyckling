class_name GpxWriter
## GPX 1.1 track of a ride with positions: one point per sample, with power, heart rate and cadence extensions.


static func has_positions(ride: Dictionary) -> bool:
	return ride.samples.lat.any(func(v): return v != null)


static func encode(ride: Dictionary) -> PackedByteArray:
	var s: Dictionary = ride.samples
	var start := int(ride.start)
	var lines := PackedStringArray([
		'<?xml version="1.0" encoding="UTF-8"?>',
		'<gpx version="1.1" creator="Cyckling" xmlns="http://www.topografix.com/GPX/1/1"'
			+ ' xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">',
		"<metadata><time>%sZ</time></metadata>" % Time.get_datetime_string_from_unix_time(start),
		"<trk><name>Cyckling ride</name><type>VirtualRide</type><trkseg>"])
	for i in s.t.size():
		if s.lat[i] == null or s.lon[i] == null:
			continue
		var point := '<trkpt lat="%.7f" lon="%.7f">' % [s.lat[i], s.lon[i]]
		if s.alt[i] != null:
			point += "<ele>%.1f</ele>" % s.alt[i]
		point += "<time>%sZ</time>" % Time.get_datetime_string_from_unix_time(start + int(s.t[i]))
		var tpx := ""
		if s.hr[i] != null:
			tpx += "<gpxtpx:hr>%d</gpxtpx:hr>" % s.hr[i]
		if s.cadence[i] != null:
			tpx += "<gpxtpx:cad>%d</gpxtpx:cad>" % roundi(s.cadence[i])
		var extensions := "" if s.power[i] == null else "<power>%d</power>" % roundi(s.power[i])
		if tpx:
			extensions += "<gpxtpx:TrackPointExtension>%s</gpxtpx:TrackPointExtension>" % tpx
		if extensions:
			point += "<extensions>%s</extensions>" % extensions
		lines.append(point + "</trkpt>")
	lines.append("</trkseg></trk></gpx>")
	return "\n".join(lines).to_utf8_buffer()
