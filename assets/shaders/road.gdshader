shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Asphalt with fine grain, repaired patches and cracks, and the white lines, from the road grid's UVs:
// u runs 0..1 across the 6 m road and v is metres along it divided by 6. 2 texture lookups.

uniform vec3 asphalt : source_color = vec3(0.3, 0.3, 0.3);
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;  // R: patches, G: cracks
const float WIDTH = 6.0;
const float GRAIN_REPEAT = 3.1;
const float WEAR_REPEAT = 37.3;  // incommensurate with the grain, and the path drifts across the tile, so no repeat shows
const float EDGE_LINE = 2.8;  // inner side of the edge lines, from the centre (m)
const float LINE = 0.12;
const float DASH = 20.0;  // 10 m dash, 10 m gap

// Coverage of a band [from, to] in x, smoothed over one pixel so lines never shimmer.
float band(float x, float from, float to) {
	float w = fwidth(x);
	return clamp((x - from) / w + 0.5, 0.0, 1.0) * clamp((to - x) / w + 0.5, 0.0, 1.0);
}

void fragment() {
	float across = (UV.x - 0.5) * WIDTH;
	float along = UV.y * WIDTH;
	vec3 col = asphalt * texture(grain, vec2(across, along) / GRAIN_REPEAT).r;
	vec2 worn = texture(wear, vec2(across / WEAR_REPEAT + along / (WEAR_REPEAT * 7.31), along / WEAR_REPEAT)).rg;
	col *= 1.0 - 0.35 * worn.r;  // darker patches of newer tarmac
	col *= 1.0 - 0.45 * smoothstep(0.55, 1.0, worn.g);  // sealed cracks: only their cores, so they stay thin
	float lines = max(band(abs(across), EDGE_LINE, EDGE_LINE + LINE), band(across, -LINE / 2.0, LINE / 2.0) * step(fract(along / DASH), 0.5));
	ALBEDO = mix(col, vec3(0.92, 0.92, 0.9), lines * (1.0 - 0.5 * worn.g));
	ROUGHNESS = mix(0.9, 0.6, lines);
}
