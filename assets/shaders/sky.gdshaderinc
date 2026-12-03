// Shared by sky_high and sky_low: a scattering gradient, sun or moon disc with glow, and plane-projected clouds.
// No raymarching: at most 3 texture lookups per cloud layer. Colours come from SkyPalette via FreeRideWorld.

uniform vec3 zenith_color : source_color = vec3(0.2, 0.42, 0.82);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 ground_color : source_color = vec3(0.5, 0.58, 0.5);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform float sun_size = 0.035;  // disc radius, radians
uniform float sun_glow = 1.0;  // 1 by day, faint at night
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.62, 0.7, 0.82);
uniform float cloud_cover = 0.62;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;

// Coverage and shading of one cloud layer; xy: amount, lit-to-shade.
vec2 cloud_layer(vec2 plane, vec2 sun_xz, float scale, vec2 wind, float cover) {
	vec2 uv = plane * scale + wind * TIME;
	float n = texture(cloud_noise, uv).r * 0.65 + texture(cloud_noise, uv * 2.7 + 0.31).r * 0.35;
	float amount = smoothstep(1.0 - cover, 1.25 - cover, n);
	// Denser toward the sun means light passed through more cloud: shade the underside.
	float toward = texture(cloud_noise, uv + sun_xz * 0.03).r;
	return vec2(amount, clamp((toward - n) * 4.0 + 0.45, 0.0, 1.0));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float up = d.y;
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(up, 0.0, 1.0), 0.45));
	col = mix(col, ground_color, smoothstep(-0.05, -0.6, up));  // haze first, so gaps at the land's edge read as haze
	float s = max(dot(d, sun), 0.0);
	// Mie-like glow around the sun, and the horizon warmed on the sun's side.
	col += sun_color * (pow(s, 8.0) * 0.25 + pow(s, 64.0) * 0.6) * sun_glow;
	col = mix(col, sun_color, exp(-abs(up) * 9.0) * pow(s, 3.0) * 0.35 * sun_glow);
	col = mix(col, sun_color * (1.0 + 0.6 * sun_glow) + 0.4 * sun_glow, smoothstep(cos(sun_size), cos(sun_size * 0.85), dot(d, sun)));
	if (!AT_CUBEMAP_PASS && up > 0.0) {
		vec2 plane = d.xz / (up + 0.12);
		float fade = smoothstep(0.02, 0.3, up);  // clouds thin out into the horizon haze
		vec2 c = cloud_layer(plane, sun.xz, 0.09, vec2(0.0012, 0.0004), cloud_cover);
#ifdef TWO_LAYERS
		vec2 high = cloud_layer(plane, sun.xz, 0.035, vec2(0.0006, -0.0003), cloud_cover * 0.7);
		col = mix(col, mix(cloud_lit, cloud_shade, high.y * 0.6), high.x * fade * 0.6);
#endif
		vec3 cloud = mix(cloud_lit, cloud_shade, c.y) + sun_color * pow(s, 6.0) * 0.3 * sun_glow;
		col = mix(col, cloud, c.x * fade);
	}
	COLOR = col;
}
