shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
// The floor of a wood (docs/specs/collserola.md): oak leaves lying every way
// over dark earth, needles between them, moss where it is damp and thin
// grass where the sun gets in.

uniform vec3 leaf_color : source_color = vec3(0.47, 0.37, 0.24);
uniform vec3 moss_color : source_color = vec3(0.36, 0.41, 0.2);
uniform vec3 earth_color : source_color = vec3(0.27, 0.21, 0.15);
uniform float grime : hint_range(0.0, 1.0) = 0.4;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// One leaf to a square, turned and shoved about: x how much of it is here, y its tone.
vec2 leaves(vec2 p, float salt, float edge) {
	vec2 cell = floor(p);
	float r = hash21(cell + salt);
	float a = r * 6.2832;
	vec2 at = fract(p) - 0.5 - (vec2(hash21(cell + salt + 3.1), hash21(cell + salt + 7.7)) - 0.5) * 0.3;
	at = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * at;
	float wide = 0.17 * (1.0 - at.x * at.x * 6.5);
	float on = (1.0 - smoothstep(-edge, edge, abs(at.y) - wide)) * step(abs(at.x), 0.39) * step(0.25, r);
	return vec2(on, hash21(cell + salt + 1.9));
}

void vertex() {
	v_world_pos = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 w = v_world_pos.xz;
	float px = max(length(fwidth(w)), 0.0001);
	float detail = 1.0 - smoothstep(0.02, 0.09, px);
	float drift = value_noise(w * 0.21) * 0.65 + value_noise(w * 0.63 + 9.0) * 0.35;
	float moss = smoothstep(0.48, 0.66, value_noise(w * 0.17 + 31.0) * 0.7 + value_noise(w * 0.9) * 0.3);
	vec3 ground = mix(earth_color, leaf_color, 0.55 + 0.45 * drift);
	vec3 col = ground;
	for (int k = 0; k < 2; k++) {
		float scale = k == 0 ? 7.0 : 5.0;
		vec2 leaf = leaves(w * scale + float(k) * 4.3, float(k) * 13.0, px * scale);
		vec3 tone = leaf_color * mix(0.72, 1.35, leaf.y);
		tone = mix(tone, tone * vec3(1.15, 0.86, 0.66), step(0.72, leaf.y));
		col = mix(col, tone, leaf.x * detail * 0.9);
	}
	float tufts = value_noise(w * 6.0) * 0.6 + value_noise(w * 17.0) * 0.4;
	col = mix(col, moss_color * mix(0.72, 1.25, tufts), moss * smoothstep(0.2, 0.6, tufts + 0.2) * 0.85);
	col *= mix(1.0, 0.8, smoothstep(0.55, 0.85, value_noise(w * 0.33 + 5.0)) * grime);
	float matte = 0.96;
	float shine = 0.08;
	rain_on_soil(1.0, v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
