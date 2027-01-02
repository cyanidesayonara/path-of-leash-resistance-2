shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// Small square blocks, dull red with lines of cream ones crossing on the slant, as in
// the garden half of the square at Pep Ventura (docs/specs/barri-style.md, Ground).

uniform vec3 block_color : source_color = vec3(0.66, 0.46, 0.41);
uniform vec3 line_color : source_color = vec3(0.8, 0.75, 0.67);
uniform float block = 0.2; // m
uniform float every = 5.0; // blocks from line to line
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
	vec2 p = w / block;
	float fw = max(length(fwidth(p)), 0.001);
	float detail = 1.0 - smoothstep(0.25, 0.9, fw);
	vec2 id = floor(p);
	vec2 q = fract(p);
	float on = max(1.0 - step(0.5, mod(id.x + id.y, every)), 1.0 - step(0.5, mod(id.x - id.y, every)));
	// from afar the lattice is one tone: its lines are two blocks in five, less where they cross
	float share = (2.0 * every - 1.0) / (every * every);
	float t = hash21(id);
	vec3 col = mix(block_color, line_color, mix(share, on, detail));
	col *= mix(1.0, 0.88 + 0.22 * t, detail);
	vec2 e = min(q, 1.0 - q);
	float joint = (1.0 - smoothstep(0.02, 0.05 + fw * 0.5, min(e.x, e.y))) * detail;
	col *= 1.0 - 0.32 * joint;
	// Wear: big soft stains, dust in the joints, gum
	col = worn(col, w, grime);
	vec2 gc = floor(w * 2.2);
	vec2 gp = fract(w * 2.2) - vec2(hash21(gc), hash21(gc + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.035, 0.05, length(gp))) * step(0.86, hash21(gc + 7.7)) * detail;
	col = mix(col, vec3(0.3, 0.29, 0.28), gum * 0.8 * grime);
	float matte = 0.9;
	float shine = 0.2;
	rain_on(w, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
