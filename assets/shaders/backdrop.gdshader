// Distant backdrop: three layers of hill or mountain ridges painted on a ring round the camera, nearer layers
// darker, farther ones paler toward the horizon haze. The ring's UV.x runs round it (fixed to the world, so ridges
// stay put as the view turns); its local height over its radius is the tangent of the elevation above the eye.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform sampler2D ridges : filter_linear, repeat_enable;  // R rolling hills, G sharp ridges, B second rolling layer
uniform float radius = 1000.0;
uniform float ridge_shape = 0.0;  // 0 lowland, 1 mountain; eased by the world when the area changes
uniform vec3 horizon_color : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 land_color : source_color = vec3(0.3, 0.4, 0.35);

varying float elevation;

void vertex() {
	elevation = VERTEX.y / radius;
}

// Top of layer k (tangent of its elevation) at this azimuth: rolling hills blend into peaks by ridge_shape.
float top(vec4 n, float k) {
	float hills = 0.008 + 0.007 * k + (0.03 + 0.012 * k) * mix(n.r, n.b, 0.5 * k);
	float peaks = 0.012 + 0.012 * k + (0.06 + 0.012 * k) * n.g;
	return mix(hills, peaks, ridge_shape);
}

void fragment() {
	float az = UV.x;
	float h0 = top(texture(ridges, vec2(az * 3.0 + 0.13, 0.5)), 0.0);
	float h1 = top(texture(ridges, vec2(az * 5.0 + 0.41, 0.5)), 1.0);
	float h2 = top(texture(ridges, vec2(az * 7.0 + 0.77, 0.5)), 2.0);
	float layer = elevation < h0 ? 0.0 : elevation < h1 ? 1.0 : elevation < h2 ? 2.0 : 3.0;
	if (layer > 2.5) {
		discard;
	}
	// Each layer pales toward the horizon colour with distance, and a little more at its foot (haze in the valleys).
	float haze = 0.35 + 0.22 * layer + 0.12 * (1.0 - smoothstep(-0.004, 0.02, elevation));
	ALBEDO = mix(land_color, horizon_color, clamp(haze, 0.0, 1.0));
}
