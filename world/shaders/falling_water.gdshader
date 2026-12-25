shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// The curtain of water off a fountain's bowl: strands that run down it,
// thinning towards the edge of each. UV.x goes round, UV.y down.

uniform vec3 water_color : source_color = vec3(0.8, 0.9, 0.92);

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

void fragment() {
	float lanes = UV.x * 34.0;
	float id = floor(lanes);
	float strand = 1.0 - abs(fract(lanes) - 0.5) * 2.0;
	float speed = 1.2 + hash11(id) * 0.8;
	float beads = 0.55 + 0.45 * sin((UV.y * 9.0 - TIME * speed * 4.0) + hash11(id + 3.0) * 6.28);
	ALBEDO = water_color;
	ALPHA = clamp(smoothstep(0.35, 0.9, strand) * beads * 0.75, 0.0, 0.8);
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
}
