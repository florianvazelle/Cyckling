shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Leaf cards, impostors and grass: alpha-tested atlas cells (no blending, so no sorting), two-sided, and a gentle
// sway weighted by the vertex alpha (0 at the trunk, 1 at the leaf tips). The RGB is the baked crown shading.
// With grass_radius set, cards shrink to nothing between 70 % and 100 % of it from the camera, so grass thins out
// without a hard edge.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform float wind = 0.12;  // metres of sway at the tips
uniform float grass_radius = 0.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + world.x * 0.35 + world.z * 0.27) + 0.5 * sin(TIME * 3.1 + world.z * 0.6);
	VERTEX.xz += vec2(sway, sway * 0.6) * wind * COLOR.a;
	if (grass_radius > 0.0) {
		VERTEX *= 1.0 - smoothstep(0.7 * grass_radius, grass_radius, length(world - CAMERA_POSITION_WORLD));
	}
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	ALBEDO = tex.rgb * COLOR.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // the back of a card is lit like its front
	}
	ROUGHNESS = 0.9;
}
