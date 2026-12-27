shader_type spatial;

#include "res://world/shaders/wet.gdshaderinc"
// The painted ground of a superilla (docs/specs/barri-style.md, Ground):
// asphalt the cars gave back, with rings, bows, stripes, dots, a hopscotch
// and a hoop's half court in road paint, one to a square, worn where feet go.

uniform vec3 asphalt : source_color = vec3(0.42, 0.44, 0.46);
uniform vec3 paint_a : source_color = vec3(0.82, 0.62, 0.20);
uniform float square = 4.0; // m, one painted figure
uniform float grime : hint_range(0.0, 1.0) = 0.4;

const vec3 WHITE = vec3(0.58, 0.56, 0.50);
const vec3 CORAL = vec3(0.52, 0.14, 0.09);
const vec3 TEAL = vec3(0.05, 0.22, 0.24);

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

// 1 inside, by the distance to an edge, `aa` m wide.
float inside(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

float boxed(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return max(d.x, d.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world_pos.xz;
	float aa = clamp(length(fwidth(w)) * 0.6, 0.006, 0.2);
	vec2 id = floor(w / square);
	vec2 p = (fract(w / square) - 0.5) * square;
	float r = hash21(id + 2.7);
	vec2 turn = vec2(hash21(id + 5.1) < 0.5 ? -1.0 : 1.0, hash21(id + 8.3) < 0.5 ? -1.0 : 1.0);
	vec2 q = p * turn;
	float pick = hash21(id + 11.9);
	vec3 one = pick < 0.45 ? paint_a : (pick < 0.7 ? CORAL : TEAL);
	vec3 two = pick < 0.45 ? TEAL : (pick < 0.7 ? WHITE : paint_a);

	vec3 paint = one;
	float cover = 0.0;
	if (r < 0.24) {
		// Rings, one in the other
		float d = length(p);
		cover = inside(d - 1.75, aa);
		paint = mix(paint, WHITE, inside(d - 1.25, aa));
		paint = mix(paint, two, inside(d - 0.75, aa));
	} else if (r < 0.46) {
		// Bows from one corner
		float d = length(q - vec2(-2.0));
		cover = inside(d - 3.9, aa) * (1.0 - inside(d - 3.1, aa));
		float inner = inside(d - 2.4, aa) * (1.0 - inside(d - 1.5, aa));
		paint = mix(one, two, step(d, 2.7));
		cover = max(cover, inner);
	} else if (r < 0.58) {
		// Stripes to run along
		float lane = floor((q.y + 2.0) / 0.8);
		cover = inside(abs(fract((q.y + 2.0) / 0.8) - 0.5) * 0.8 - 0.22, aa) * step(lane, 3.5);
		paint = mod(lane, 2.0) < 0.5 ? one : WHITE;
	} else if (r < 0.72) {
		// Dots to jump between
		vec2 c = fract((p + 2.0) / 1.333) - 0.5;
		vec2 n = floor((p + 2.0) / 1.333);
		cover = inside(length(c) * 1.333 - 0.42, aa);
		float k = hash21(n + id * 3.0);
		paint = k < 0.4 ? one : (k < 0.7 ? two : WHITE);
	} else if (r < 0.86) {
		// A hopscotch: one, two, one, two, one
		paint = WHITE;
		float row = floor((q.x + 2.0) / 0.8);
		vec2 cell = vec2((fract((q.x + 2.0) / 0.8) - 0.5) * 0.8, q.y);
		if (mod(row, 2.0) > 0.5) {
			cell.y = abs(cell.y) - 0.4;
		}
		float d = boxed(cell, vec2(0.38));
		cover = inside(d, aa);
		paint = mix(WHITE, mod(row, 2.0) > 0.5 ? one : two, inside(d + 0.07, aa));
	} else {
		// A triangle and its shadow
		float d = max(q.x + q.y - 0.4, max(-q.x - 1.7, -q.y - 1.7));
		vec2 s = q - vec2(0.5, 0.5);
		float d2 = max(s.x + s.y - 0.4, max(-s.x - 1.7, -s.y - 1.7));
		cover = max(inside(d, aa), inside(d2, aa));
		paint = mix(two, one, inside(d, aa));
	}

	float grain = value_noise(w * 26.0) - 0.5;
	float patch = value_noise(w * 0.3 + 7.0);
	vec3 col = asphalt * (0.94 + 0.12 * patch + 0.10 * grain);
	float worn = smoothstep(0.62, 0.86, value_noise(w * 1.1) * 0.7 + value_noise(w * 7.0) * 0.3);
	col = mix(col, paint * (0.95 + 0.06 * grain), cover * (1.0 - worn * grime));
	float matte = 0.92;
	float shine = 0.15;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
