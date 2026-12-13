shader_type spatial;
// Barcelona street asphalt (docs/ART_DIRECTION.md): dark warm slate tarmac
// with subtle aggregate grain and crisp painted centre dashes.

uniform vec3 asphalt_color : source_color = vec3(0.26, 0.27, 0.30);
uniform vec3 paint_color : source_color = vec3(0.92, 0.89, 0.82);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = (hash21(floor(v_world_pos.xz * 22.0)) - 0.5) * 0.06;
	float macro = (hash21(floor(v_world_pos.xz * 1.5)) - 0.5) * 0.03;
	vec3 col = asphalt_color * (1.0 + grain + macro);
	// Subtle dashed lane divider along UV.y center
	float center_line = 1.0 - smoothstep(0.012, 0.02, abs(UV.y - 0.5));
	float dash = step(0.42, fract(v_world_pos.x * 0.22));
	col = mix(col, paint_color, center_line * dash * 0.72);
	ALBEDO = col;
	ROUGHNESS = 0.92;
}
