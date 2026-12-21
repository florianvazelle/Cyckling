class_name HudFormat
## Text and numbers shown on the ride HUD and report, kept pure so they can be tested.

## [upper bound in % FTP, word] for each power zone (Coggan-style).
const ZONES := [[56.0, "recovery"], [76.0, "easy"], [91.0, "tempo"], [106.0, "threshold"], [121.0, "VO2max"],
	[INF, "anaerobic"]]
const WEEKDAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
	"November", "December"]


static func zone_word(pct: float) -> String:
	for zone in ZONES:
		if pct < zone[0]:
			return TranslationServer.translate(zone[1])
	return TranslationServer.translate(ZONES.back()[1])


static func mmss(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


## The workout banner's two lines, the block being ridden first:
## now "Sweet Spot 3x12 · threshold 2 of 3 · 9:58 left · target 180 W" ("on feel" in place of the target, and no
## target for a free ride block: "… · free ride · 9:58 left"), next "Next: 4:00 easy at 110 W", "Next: 10:00 free ride"
## or "Last block". left_s and target_w are the current block's.
static func workout_banner(name: String, segments: Array, index: int, ftp: int, offset: float, left_s: int,
		target_w: int) -> Dictionary:
	var block: Dictionary = segments[index]
	var free: bool = block.get("free", false)
	var alike := func(s): return s.from == block.from and s.to == block.to and s.get("free", false) == free
	var same := segments.filter(alike)
	var nth := segments.slice(0, index + 1).filter(alike).size()
	var now := "%s · %s" % [name, TranslationServer.translate("free ride") if free else zone_word((block.from + block.to) / 2.0)]
	if same.size() > 1:
		now += TranslationServer.translate(" %d of %d") % [nth, same.size()]
	now += " · " + TranslationServer.translate("%s left") % mmss(left_s)
	if not free:
		now += " · " + (TranslationServer.translate("on feel") if WorkoutPlayer.is_on_feel(block)
			else TranslationServer.translate("target %d W") % target_w)
	var next := TranslationServer.translate("Last block")
	if index + 1 < segments.size():
		var following: Dictionary = segments[index + 1]
		var pct: float = (following.from + following.to) / 2.0
		if following.get("free", false):
			return {"now": now, "next": TranslationServer.translate("Next: %s free ride") % mmss(following.duration)}
		next = TranslationServer.translate("Next: %s %s at %d W") % [mmss(following.duration), zone_word(pct),
			roundi(pct / 100.0 * ftp * (1.0 + offset))]
	return {"now": now, "next": next}


## Current lap number, its moving time, and the best completed lap time (or -1).
static func lap_times(lap_starts: Array, sample_count: int) -> Dictionary:
	var best := -1
	for i in lap_starts.size() - 1:
		var time: int = lap_starts[i + 1] - lap_starts[i]
		if best < 0 or time < best:
			best = time
	return {"lap": lap_starts.size(), "time": sample_count - int(lap_starts.back()), "best": best}


## "62 % FTP · 2.4 W/kg", or "" without power.
static func power_subline(power: Variant, ftp: int, weight_kg: float) -> String:
	if power == null:
		return ""
	return "%d %% FTP · %.1f W/kg" % [roundi(power * 100.0 / ftp), power / weight_kg]


## "Monday 3 March 2025, 07:05" in local time.
static func date_line(start: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(start + Time.get_time_zone_from_system().bias * 60)
	return "%s %d %s %d, %02d:%02d" % [TranslationServer.translate(WEEKDAYS[d.weekday]), d.day,
		TranslationServer.translate(MONTHS[d.month - 1]), d.year, d.hour, d.minute]


## The caption, number and unit of the HUD's trainer-side − + pair for a RideKeys.target kind: ["Gear", "12", "/ 24"],
## or ["Intensity", "+5", "%"]. value is the gear or the intensity offset (0.05 = +5 %).
## The caption is left for its label to translate.
static func adjust_parts(kind: String, value: float) -> Array:
	match kind:
		"gear":
			return ["Gear", str(int(value)), "/ %d" % TrainerService.GEARS]
		"intensity":
			return ["Intensity", "%+d" % roundi(value * 100), "%"]
	return ["", "", ""]


## The banner prompt for the ride state, or "" when the banner shows its usual context. Quiet data wins.
static func ride_prompt(state: RideRecorder.State, auto_paused: bool, quiet: bool) -> String:
	if quiet:
		return TranslationServer.translate("Your power meter went quiet")
	if state == RideRecorder.State.IDLE:
		return TranslationServer.translate("Start pedalling to begin")
	if state == RideRecorder.State.PAUSED and auto_paused:
		return TranslationServer.translate("Paused · Start pedalling to resume")
	return ""


## Heart rate chart scale: 50 % to 100 % of max heart rate, or 60–200 bpm when it is unset.
static func hr_range(max_hr: Variant) -> Vector2i:
	return Vector2i(roundi(max_hr * 0.5), int(max_hr)) if max_hr else Vector2i(60, 200)


## "1.50 km to the top · 90 m to climb · 9:00"; left is the formatted distance.
static func climb_line(left: String, height_left: float, seconds: int) -> String:
	return TranslationServer.translate("%s to the top · %d m to climb · %s") % [left, roundi(maxf(height_left, 0.0)), mmss(seconds)]


## "300 m sprint in 320 m" before the start, then "300 m sprint · 150 m to go · 0:11 · rival 6 m ahead".
## gap is the rider's lead over the rival in metres (negative: the rival is ahead).
static func sprint_line(length: int, to_start: float, to_line: float, seconds: int, gap: float) -> String:
	if to_start > 0.0:
		return TranslationServer.translate("%d m sprint in %d m") % [length, roundi(to_start)]
	var rival: String = TranslationServer.translate("level with the rival")
	if roundi(gap) < 0:
		rival = TranslationServer.translate("rival %d m ahead") % -roundi(gap)
	elif roundi(gap) > 0:
		rival = TranslationServer.translate("you lead by %d m") % roundi(gap)
	return TranslationServer.translate("%d m sprint · %d m to go · %s · %s") % [length, roundi(maxf(to_line, 0.0)), mmss(seconds), rival]


## Two lines for the result card: "0:21 · 610 W average · 820 W peak" and "You won by 0.8 s · best 0:14".
## margin is the rival's time minus the rider's (positive: the rider won); best is -1 when there is none.
static func sprint_result(seconds: int, avg_w: int, peak_w: int, margin: float, best: int, new_best: bool) -> String:
	var winner: String = TranslationServer.translate("Dead heat with the rival")
	if margin >= 0.05:
		winner = TranslationServer.translate("You won by %.1f s") % margin
	elif margin <= -0.05:
		winner = TranslationServer.translate("Rival won by %.1f s") % -margin
	var record: String = TranslationServer.translate("new best!") if new_best else TranslationServer.translate("best %s") % (mmss(best) if best >= 0 else "–")
	return "%s\n%s · %s" % [TranslationServer.translate("%s · %d W average · %d W peak") % [mmss(seconds), avg_w, peak_w], winner, record]


## The block list with repeats folded: an interval set reads "3 × 1:00 at 220 W, 2:00 at 110 W" on one line.
## Returns [{text, segments}], the blocks one line stands for (once each).
static func block_lines(segments: Array, ftp: int) -> Array:
	var texts := segments.map(func(s): return block_text(s, ftp))
	var lines := []
	var i := 0
	while i < texts.size():
		var period := 1
		var times := 1
		for p in [1, 2, 3]:  # the longest run of one block, or of a pair or trio, repeated back to back
			var n := 1
			while i + (n + 1) * p <= texts.size() and texts.slice(i + n * p, i + (n + 1) * p) == texts.slice(i, i + p):
				n += 1
			if n > 1 and n * p > times * period:
				period = p
				times = n
		var group := texts.slice(i, i + period)
		lines.append({"text": TranslationServer.translate("%d × %s") % [times, ", ".join(group)] if times > 1 else group[0],
			"segments": segments.slice(i, i + period)})
		i += times * period
	return lines


static func block_text(s: Dictionary, ftp: int) -> String:
	if s.get("free", false):
		return TranslationServer.translate("%d:%02d free ride") % [s.duration / 60, s.duration % 60]
	var from := roundi(s.from / 100.0 * ftp)
	var to := roundi(s.to / 100.0 * ftp)
	var watts := "%d W" % from if from == to else TranslationServer.translate("%d to %d W") % [from, to]
	var on_feel := " (%s)" % TranslationServer.translate("on feel") if WorkoutPlayer.is_on_feel(s) else ""
	return TranslationServer.translate("%d:%02d at %s%s") % [s.duration / 60, s.duration % 60, watts, on_feel]


## Debug view: "Virtual shifting on · gear 12/24", or "Virtual shifting off: ERG on" with gears_off_reason().
static func shifting_line(off_reason: String, gear: int) -> String:
	if off_reason == "":
		return TranslationServer.translate("Virtual shifting on") + " · %d/%d" % [gear, TrainerService.GEARS]
	return TranslationServer.translate("Virtual shifting off: %s") % TranslationServer.translate(off_reason)


## Debug view: the last command sent to the trainer ({"erg"|"sim": value}), the mode and the road grade.
static func trainer_command(sent: Dictionary, mode: String, road_grade: float) -> String:
	var line := "%s · road %.1f %%" % [mode, road_grade]
	if sent.is_empty():
		return line + "\nnothing sent yet"
	var kind: String = sent.keys()[0]
	var value = sent[kind]
	match kind:
		"erg": return line + "\nsent ERG %d W" % value
		_: return line + "\nsent grade %.2f %%" % value


## Grade readout mode, from the grade as shown (0.1 %): "up" (▲), "down" (▼) or "flat" (no arrow).
static func grade_mode(grade: float) -> String:
	var shown := snappedf(grade, 0.1)
	return "up" if shown > 0.0 else "down" if shown < 0.0 else "flat"


## Grade readout text colour: blue downhill, then the climb profile's green, yellow and orange, and the theme's
## error red from 9 % (the zone red is under 4.5:1 on the HUD panel).
static func grade_text_colour(grade: float) -> Color:
	var zones := WorkoutGraph.ZONES
	if grade < -1.0:
		return zones[1][1]
	return zones[2][1] if grade < 3.0 else zones[3][1] if grade < 6.0 else zones[4][1] if grade < 9.0 else UI.C.error
