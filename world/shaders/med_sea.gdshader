shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Stylized diorama Mediterranean sea shader for Barceloneta: turquoise shore
// gradient, gentle rolling surf foam along the beach edge, and sunlit ripples.

uniform vec3 shallow_color : source_color = vec3(0.14, 0.72, 0.78);
uniform vec3 deep_color : source_color = vec3(0.07, 0.42, 0.58);
uniform vec3 foam_color : source_color = vec3(0.95, 0.96, 0.92);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float shore = clamp(UV.y, 0.0, 1.0);
	float t = TIME;
	float w1 = sin(world_pos.z * 0.85 - t * 1.6 + sin(world_pos.x * 0.12) * 1.8);
	float w2 = sin(world_pos.z * 1.55 - t * 2.2 - world_pos.x * 0.09);
	float swell = w1 * 0.65 + w2 * 0.35;

	// Turquoise near the sand transitioning into deeper Mediterranean cerulean
	vec3 col = mix(shallow_color, deep_color, smoothstep(0.05, 0.85, shore));
	col += vec3(0.04, 0.07, 0.07) * swell;

	// Animated surf foam bands lapping the beach edge (shore ~ 0)
	float foam_band = smoothstep(0.55, 0.95, swell) * (1.0 - smoothstep(0.0, 0.34, shore));
	float edge_foam = (1.0 - smoothstep(0.0, 0.07, shore)) * (0.65 + 0.35 * sin(world_pos.x * 0.8 + t * 1.8));
	float foam = clamp(foam_band * 0.75 + edge_foam, 0.0, 1.0);

	ALBEDO = mix(col, foam_color, foam);
	ROUGHNESS = mix(0.16, 0.65, foam);
	SPECULAR = mix(0.65, 0.15, foam);
}
