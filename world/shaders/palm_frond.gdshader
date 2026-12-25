shader_type spatial;
render_mode cull_disabled;
// A palm's fronds (docs/specs/barri-style.md, Street furniture): each is one
// arching rib with leaflets either side. UV.x runs out along the frond, so
// the tips sway most; UV.y is each frond's own number, so no two move
// together. Lit from both sides, the leaflets letting some sun through.

uniform vec3 leaf_dark : source_color = vec3(0.18, 0.31, 0.16);
uniform vec3 leaf_light : source_color = vec3(0.47, 0.6, 0.27);
uniform vec3 dry_color : source_color = vec3(0.62, 0.52, 0.3);
uniform float sway_amp = 0.22;
uniform float sway_speed = 1.15;

varying float v_age;

void vertex() {
	float phase = UV.y * 41.0 + MODEL_MATRIX[3].x * 0.31 + MODEL_MATRIX[3].z * 0.47;
	float tip = UV.x * UV.x;
	float gust = 0.7 + 0.3 * sin(TIME * 0.31 + MODEL_MATRIX[3].x * 0.05);
	VERTEX.y += sin(TIME * sway_speed + phase) * sway_amp * tip * gust;
	VERTEX.x += sin(TIME * sway_speed * 0.8 + phase * 1.7) * sway_amp * 0.7 * tip * gust;
	VERTEX.z += cos(TIME * sway_speed * 0.7 + phase) * sway_amp * 0.4 * tip * gust;
	v_age = UV.y;
}

void fragment() {
	vec3 col = mix(leaf_dark, leaf_light, 0.25 + 0.65 * UV.x);
	// The lowest fronds are the oldest: yellowing, dry at the tips.
	col = mix(col, dry_color, smoothstep(0.72, 1.0, v_age) * (0.35 + 0.5 * UV.x));
	ALBEDO = col;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	BACKLIGHT = col * 0.45;
}
