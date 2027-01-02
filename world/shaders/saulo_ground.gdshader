shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
// Sauló (docs/specs/barri-style.md, Ground): the packed granite sand of
// Barcelona's parks and hill paths: pale and warm, gritty, scattered with
// small stones, scuffed paler where feet go, darker and damp in hollows,
// rutted by rain.

uniform vec3 sand_color : source_color = vec3(0.79, 0.7, 0.56);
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

void vertex() {
	v_world_pos = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 w = v_world_pos.xz;
	float fw = max(length(fwidth(w * 30.0)), 0.001);
	float detail = 1.0 - smoothstep(0.5, 2.0, fw);
	// Grit: two scales of speckle, faded out where they would shimmer.
	float grit = (hash21(mod(floor(w * 60.0), 512.0)) - 0.5) * 0.12 * (1.0 - smoothstep(0.18, 0.5, fw));
	grit += (value_noise(w * 12.0) - 0.5) * 0.1;
	// Small stones: a scatter of darker and paler pebbles.
	vec2 sc = floor(w * 9.0);
	vec2 sp = fract(w * 9.0) - vec2(hash21(sc), hash21(sc + 2.1)) * 0.6 - 0.2;
	float stone = (1.0 - smoothstep(0.06, 0.11, length(sp))) * step(0.72, hash21(sc + 5.3));
	float stone_tone = hash21(sc + 8.8) > 0.5 ? 1.18 : 0.72;
	// Scuffed lanes, damp hollows, rain ruts running across the slope.
	float lane = smoothstep(0.4, 0.75, value_noise(w * 0.12));
	float damp = smoothstep(0.55, 0.8, value_noise(w * 0.25 + 7.0));
	float rut = smoothstep(0.08, 0.0, abs(value_noise(vec2(w.x * 0.6, w.y * 0.08)) - 0.5));
	vec3 col = sand_color * 0.93 * (1.0 + grit);
	col *= mix(1.0, 1.08, lane);
	col = mix(col, col * stone_tone, stone * detail * 0.8);
	col = mix(col, col * vec3(0.78, 0.74, 0.7), damp * 0.6 * grime);
	col = mix(col, col * 0.86, rut * 0.5 * grime);
	float matte = 0.95 - lane * 0.08;
	float shine = 0.12;
	rain_on_soil(0.6, v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
