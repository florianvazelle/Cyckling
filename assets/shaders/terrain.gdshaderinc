// Shared by terrain and terrain_low: the area tint from the vertex colour with painted grass detail, the gravel
// shoulder from the vertex alpha, rock on steep slopes, and a large-scale variation that hides the tiling.
// High: at most 4 lookups (grass, dirt where there is any, rock where it is steep, macro). Low: grass and macro.
// Toward the terrain's outer edge and the far plane the ground fades into the horizon colour, so its edge never shows.

render_mode cull_back, specular_disabled;

uniform sampler2DArray layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // grass, dirt, rock
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec3 horizon_color : source_color = vec3(0.72, 0.84, 0.95);
uniform float fade_far = 1200.0;  // the camera's far plane
const float TILE = 4.0;  // metres per texture repeat
const float MACRO_TILE = 90.0;
const vec3 GRASS_MEAN = vec3(0.55, 0.68, 0.3);  // the grass layer's average, so it only adds detail to the tint
const vec3 GRAVEL = vec3(0.55, 0.46, 0.34);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = world_pos.xz / TILE;
	vec3 ground = COLOR.rgb * texture(layers, vec3(uv, 0.0)).rgb / GRASS_MEAN;
#ifdef LOW
	ground = mix(ground, GRAVEL, COLOR.a);
#else
	if (COLOR.a > 0.01) {
		ground = mix(ground, texture(layers, vec3(uv, 1.0)).rgb, COLOR.a);
	}
	float rock = smoothstep(0.32, 0.5, 1.0 - world_normal.y);
	if (rock > 0.01) {  // projected from the side, so cliffs don't stretch the texture
		vec2 side = abs(world_normal.x) > abs(world_normal.z) ? world_pos.zy : world_pos.xy;
		ground = mix(ground, texture(layers, vec3(side / TILE, 2.0)).rgb, rock);
	}
#endif
	ground *= mix(0.8, 1.2, smoothstep(0.67, 1.0, texture(macro, world_pos.xz / MACRO_TILE).r));
	float fade = max(smoothstep(0.55, 1.0, UV2.x), smoothstep(0.75, 0.95, length(VERTEX) / fade_far));
	ALBEDO = ground * (1.0 - fade);
	EMISSION = horizon_color * fade;
	ROUGHNESS = 1.0;
}
