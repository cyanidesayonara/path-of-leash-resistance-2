shader_type spatial;
// Mediterranean plane-tree canopy (docs/ART_DIRECTION.md Pillar 3): gentle
// breeze sway so every frame has subtle life, with warm sunlit sage tones.

uniform vec3 leaf_dark : source_color = vec3(0.24, 0.42, 0.25);
uniform vec3 leaf_light : source_color = vec3(0.45, 0.62, 0.32);
uniform float sway_amp = 0.08;
uniform float sway_speed = 1.6;
global uniform vec3 gust; // downwind, 0-1 long (docs/specs/weather.md)

// The crown has its own light and dark in its colors (tools/sculpt/trees.py).
uniform bool shaded = false;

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

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float leaf_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	float far = clamp(length(VERTEX) / 60.0, 0.0, 1.0);
	float leaf = mix(leaf_noise(v_local * 9.0 + 40.0), 0.5, far);
	float bunch = leaf_noise(v_local * 3.3 + 7.0);
	if (!IN_SHADOW_PASS && dot(NORMAL, VIEW) < 0.34 * leaf * (1.0 - far)) {
		discard;  // a ragged edge, leaf by leaf
	}
	float light = shaded ? COLOR.r : clamp(v_local.y * 0.45 + 0.55, 0.0, 1.0);
	float share = light * 0.8 + (leaf - 0.5) * 0.42 + (bunch - 0.5) * 0.3 + 0.08;
	ALBEDO = mix(leaf_dark, leaf_light, clamp(share, 0.0, 1.0));
	ROUGHNESS = 0.82;
	BACKLIGHT = leaf_light * 0.16;
}
