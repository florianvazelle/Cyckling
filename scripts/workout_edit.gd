class_name WorkoutEdit
## The workout editor's model, apart from its screen. The editor works on items: a block
## {kind: "steady"|"ramp"|"free", duration, from, to} (% FTP) or a group {times, blocks: [block, …]}.
## Saved workouts keep flat segments, as imports do, plus a layout of their groups.

const LIMITS := {"duration": [10, 14400, 5], "pct": [20.0, 300.0], "times": [2, 30], "total": 36000}


## "free" for a free ride block, "steady" for one target, "ramp" otherwise.
static func kind_of(segment: Dictionary) -> String:
	if segment.get("free", false):
		return "free"
	return "steady" if segment.from == segment.to else "ramp"


## An item block from a segment, inside the limits.
static func block(segment: Dictionary) -> Dictionary:
	return clamp_block({"kind": kind_of(segment), "duration": segment.duration, "from": segment.from, "to": segment.to})


static func clamp_block(b: Dictionary) -> Dictionary:
	var d: Array = LIMITS.duration
	var out := b.duplicate()
	out.duration = clampi(snappedi(int(b.duration), d[2]), d[0], d[1])
	out.from = clampf(roundf(b.from), LIMITS.pct[0], LIMITS.pct[1])
	out.to = clampf(roundf(b.to), LIMITS.pct[0], LIMITS.pct[1])
	if out.kind == "steady":
		out.to = out.from
	return out


static func _segment(b: Dictionary) -> Dictionary:
	if b.kind == "free":
		return {"duration": b.duration, "from": 50.0, "to": 50.0, "free": true}
	return {"duration": b.duration, "from": float(b.from), "to": float(b.from if b.kind == "steady" else b.to)}


## {segments, layout}: the flat blocks the player rides, and each group as {start, count, times}.
static func flatten(items: Array) -> Dictionary:
	var segments := []
	var layout := []
	for item in items:
		if item.has("blocks"):
			layout.append({"start": segments.size(), "count": item.blocks.size(), "times": item.times})
			for i in item.times:
				for b in item.blocks:
					segments.append(_segment(b))
		else:
			segments.append(_segment(item))
	return {"segments": segments, "layout": layout}


## Items back from saved segments: the layout's groups when there is one, else repeated runs of up to 3 blocks
## folded as the block list does (imports and copies).
static func items_from(segments: Array, layout: Array = []) -> Array:
	var items := []
	var i := 0
	if not layout.is_empty():
		for g in layout:
			while i < int(g.start):
				items.append(block(segments[i]))
				i += 1
			items.append({"times": int(g.times), "blocks": segments.slice(i, i + int(g.count)).map(block)})
			i += int(g.count) * int(g.times)
		while i < segments.size():
			items.append(block(segments[i]))
			i += 1
		return items
	while i < segments.size():
		var period := 1
		var times := 1
		for p in [1, 2, 3]:  # the longest run of one block, or of a pair or trio, repeated back to back
			var n := 1
			while i + (n + 1) * p <= segments.size() and segments.slice(i + n * p, i + (n + 1) * p) == segments.slice(i, i + p):
				n += 1
			if n > 1 and n * p > times * period:
				period = p
				times = n
		if times > 1:
			items.append({"times": mini(times, LIMITS.times[1]), "blocks": segments.slice(i, i + period).map(block)})
			i += mini(times, LIMITS.times[1]) * period
		else:
			items.append(block(segments[i]))
			i += 1
	return items


## Seconds the items last.
static func total(items: Array) -> int:
	var seconds := 0
	for s in flatten(items).segments:
		seconds += s.duration
	return seconds


## "" when the workout can be saved, else the reason (untranslated, for tr()).
static func validate(items: Array, name: String) -> String:
	if items.is_empty():
		return "The workout needs at least one block."
	if name.strip_edges() == "":
		return "Give the workout a name."
	if total(items) > LIMITS.total:
		return "A workout lasts 10 hours at most."
	return ""
