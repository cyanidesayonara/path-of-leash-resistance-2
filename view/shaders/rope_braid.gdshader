shader_type spatial;
// Hero braided leash shader (docs/ART_DIRECTION.md Pillar 2): chunky woven
// cord with diagonal braid stripe, normal relief, and subtle self-lit
// saturation so the saffron leash stays vibrant even in golden-hour shade.

uniform vec3 rope_color : source_color = vec3(1.0, 0.69, 0.125);
uniform vec3 stripe_color : source_color = vec3(0.95, 0.44, 0.18);
uniform float tension = 0.0;

void fragment() {
	float u = UV.x;
	float v = UV.y;
	// Diagonal braided cord weave
	float braid_a = sin((u * 3.0 + v * 14.0) * 6.28318);
	float braid_b = sin((u * 3.0 - v * 14.0) * 6.28318);
	float weave = 0.5 + 0.25 * (braid_a + braid_b);
	float stripe = smoothstep(0.65, 0.85, sin((u * 1.0 + v * 6.0) * 6.28318));
	vec3 base = mix(rope_color, stripe_color, stripe * 0.55);
	base *= 0.82 + 0.28 * weave;
	ALBEDO = base;
	ROUGHNESS = mix(0.68, 0.42, tension);
	// Keep the hero rope vivid even inside deep navy shadows (look.md known issue)
	EMISSION = base * (0.14 + 0.28 * tension);
}
