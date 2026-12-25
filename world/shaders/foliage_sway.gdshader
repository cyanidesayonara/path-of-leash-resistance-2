shader_type spatial;
// Mediterranean plane-tree canopy (docs/ART_DIRECTION.md Pillar 3): gentle
// breeze sway so every frame has subtle life, with warm sunlit sage tones.

uniform vec3 leaf_dark : source_color = vec3(0.24, 0.42, 0.25);
uniform vec3 leaf_light : source_color = vec3(0.45, 0.62, 0.32);
uniform float sway_amp = 0.08;
uniform float sway_speed = 1.6;
global uniform vec3 gust; // downwind, 0-1 long (docs/specs/weather.md)

varying vec3 v_local;
varying vec3 v_world;

void vertex() {
	v_local = VERTEX;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = wp.x * 0.37 + wp.z * 0.53;
	float sway = sin(TIME * sway_speed + phase) * sway_amp * max(VERTEX.y + 0.6, 0.0);
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + phase) * sway_amp * 0.6 * max(VERTEX.y + 0.6, 0.0);
	vec3 wind = inverse(mat3(MODEL_MATRIX)) * gust;
	VERTEX += wind * (0.24 + 0.09 * sin(TIME * 7.0 + phase)) * max(VERTEX.y + 0.6, 0.0);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float dapple = 0.5 + 0.5 * sin(v_world.x * 3.1) * cos(v_world.z * 3.1);
	float top_glow = clamp(v_local.y * 0.45 + 0.55, 0.0, 1.0);
	ALBEDO = mix(leaf_dark, leaf_light, clamp(top_glow * 0.7 + dapple * 0.3, 0.0, 1.0));
	ROUGHNESS = 0.82;
}
