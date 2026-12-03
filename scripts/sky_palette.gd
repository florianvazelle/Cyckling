class_name SkyPalette
## One palette per time of day. The sky shader, fog, ambient light and sun all read it, so the scenery is tinted by
## the sky it sits under. Kept apart from FreeRideWorld so tests can read it.

## zenith/horizon/ground: sky gradient. sun: rotation (degrees), colour and energy of the light, plus the disc's size
## (radians; at night the moon). ambient: colour and energy. fog: density; its colour is the horizon.
## cloud_lit/cloud_shade: cloud tops facing the sun and undersides.
const LOOKS := {
	"morning": {"zenith": Color(0.2, 0.42, 0.82), "horizon": Color(0.72, 0.84, 0.95), "ground": Color(0.5, 0.58, 0.5),
		"sun_rotation": Vector3(-50, 35, 0), "sun_color": Color(1.0, 0.97, 0.9), "sun_energy": 1.0, "sun_size": 0.035,
		"ambient": Color(0.62, 0.72, 0.88), "ambient_energy": 0.9, "fog_density": 0.0012,
		"cloud_lit": Color(1.0, 1.0, 0.98), "cloud_shade": Color(0.62, 0.7, 0.82)},
	"golden": {"zenith": Color(0.24, 0.33, 0.66), "horizon": Color(0.99, 0.72, 0.45), "ground": Color(0.55, 0.45, 0.38),
		"sun_rotation": Vector3(-12, 60, 0), "sun_color": Color(1.0, 0.76, 0.48), "sun_energy": 1.1, "sun_size": 0.05,
		"ambient": Color(0.72, 0.6, 0.62), "ambient_energy": 0.75, "fog_density": 0.0014,
		"cloud_lit": Color(1.0, 0.72, 0.45), "cloud_shade": Color(0.48, 0.42, 0.58)},
	"night": {"zenith": Color(0.01, 0.02, 0.06), "horizon": Color(0.06, 0.08, 0.16), "ground": Color(0.02, 0.03, 0.05),
		"sun_rotation": Vector3(-40, -30, 0), "sun_color": Color(0.6, 0.7, 1.0), "sun_energy": 0.15, "sun_size": 0.025,
		"ambient": Color(0.25, 0.3, 0.5), "ambient_energy": 0.35, "fog_density": 0.0012,
		"cloud_lit": Color(0.2, 0.23, 0.32), "cloud_shade": Color(0.05, 0.06, 0.1)},
}
const FIELDS := ["zenith", "horizon", "ground", "sun_rotation", "sun_color", "sun_energy", "sun_size", "ambient",
	"ambient_energy", "fog_density", "cloud_lit", "cloud_shade"]


## The palette for a time of day; unknown names get the morning.
static func look(time_of_day: String) -> Dictionary:
	return LOOKS.get(time_of_day, LOOKS.morning)


## The fog takes the horizon colour, so the land fades into the sky with no seam.
static func fog_color(time_of_day: String) -> Color:
	return look(time_of_day).horizon
