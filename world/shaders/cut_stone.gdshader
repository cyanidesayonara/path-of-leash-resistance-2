shader_type spatial;

#include "res://world/shaders/wet.gdshaderinc"
// Cut stone laid in courses (docs/specs/barri-style.md, Ground): the squares'
// long slabs, a shared street's granite, setts, kerbs and the seafront's
// boards. One drawing, told apart by the size of a piece, how the courses
// break joint and how much one piece differs from the next. Every joint is
// filtered to the pixel and fades to its average far off.

uniform vec3 stone_color : source_color = vec3(0.62, 0.6, 0.56);
// The other stone in the mix, and how many pieces are of it.
uniform vec3 other_color : source_color = vec3(0.55, 0.57, 0.58);
uniform float other_share : hint_range(0.0, 1.0) = 0.0;
uniform vec3 joint_color : source_color = vec3(0.3, 0.29, 0.27);
uniform vec2 piece = vec2(1.2, 0.4); // m, along the course and across it
uniform bool turned = false; // courses run along z, not x
// 0: joints line up into a grid. 1: every course starts where it likes.
uniform float broken : hint_range(0.0, 1.0) = 1.0;
uniform float joint = 0.006; // m, half a joint
uniform float uneven : hint_range(0.0, 1.0) = 0.12; // shade, piece to piece
uniform float speckle : hint_range(0.0, 1.0) = 0.0; // granite's grains
uniform float grain : hint_range(0.0, 1.0) = 0.0; // timber's lines
uniform float polish : hint_range(0.0, 1.0) = 0.0; // floated concrete's sheen
uniform float grime : hint_range(0.0, 1.0) = 0.4;

// What a square has laid in it in another stone (Paving.DESIGNS): 0 nothing,
// 1 a sun's rays, 2 rings, 3 diamonds, 4 stripes, 5 checks. From `design_at` (world x and
// z), every so many meters, or so many rays.
uniform int design : hint_range(0, 5) = 0;
uniform vec2 design_at = vec2(0.0);
uniform float design_every = 5.0;
uniform vec3 design_color : source_color = vec3(0.5, 0.48, 0.45);
const float DESIGN_HALF = 0.3; // m, half a line of it
const float RAY_FROM = 3.0; // m from the middle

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

// How much of a pixel `fw` wide a line `half_wide` covers at `d` from it.
float covered(float d, float half_wide, float fw) {
	float soft = max(fw, half_wide * 0.5) * 0.5;
	return clamp((half_wide + soft - d) / (2.0 * soft), 0.0, 1.0) * min(1.0, half_wide * 2.0 / fw);
}

// How much of a pixel `fw` m wide is the design's stone, at `p` m from its middle.
float designed(vec2 p, float fw) {
	float r = length(p);
	if (design == 1) {
		float turn = atan(p.y, p.x) / 6.2831853 * design_every;
		float arc = 6.2831853 * r / design_every; // m from one ray to the next
		float ray = covered(abs(fract(turn) - 0.5) * arc, arc * 0.13, fw);
		return ray * smoothstep(-fw, fw, r - RAY_FROM);
	}
	if (design == 5) {
		// m to the nearest edge each way, below 0 in every other square
		vec2 side = (0.5 - abs(fract(p / design_every * 0.5) * 2.0 - 1.0)) * design_every;
		float in_it = min(abs(side.x), abs(side.y)) * sign(side.x * side.y);
		return clamp(0.5 + in_it / max(fw, 0.02), 0.0, 1.0);
	}
	float d;
	if (design == 2) {
		d = abs(fract(r / design_every) - 0.5) * design_every;
	} else if (design == 3) {
		vec2 q = vec2(p.x + p.y * 0.62, p.x - p.y * 0.62);
		vec2 to = abs(fract(q / design_every) - 0.5) * design_every * 0.85;
		d = min(to.x, to.y);
	} else {
		d = abs(fract(p.y / design_every) - 0.5) * design_every;
	}
	return covered(d, DESIGN_HALF, fw);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world_pos.xz;
	vec2 q = turned ? w.yx : w;
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	vec2 fw = max(vec2(length(vec2(dx.x, dy.x)), length(vec2(dx.y, dy.y))), 1e-5);
	vec2 told = 1.0 - smoothstep(piece * 0.3, piece * 0.8, fw);
	float near = min(told.x, told.y);

	float course = floor(q.y / piece.y);
	float shift = hash21(vec2(course, 5.3)) * broken;
	float along = q.x / piece.x + shift;
	vec2 id = vec2(floor(along), course);
	vec2 in_piece = vec2(fract(along), fract(q.y / piece.y)) - 0.5;
	vec2 to_edge = (0.5 - abs(in_piece)) * piece;
	vec2 lines = mix(
			joint * 2.0 / piece,
			vec2(covered(to_edge.x, joint, fw.x), covered(to_edge.y, joint, fw.y)), told);
	float gap = max(lines.x, lines.y);

	float one = hash21(id + 3.7);
	// Most pieces are one stone or the other, and some are in between.
	float is_other = smoothstep(-0.22, 0.22, other_share - one);
	is_other = other_share > 0.0 ? mix(other_share, is_other, near) : 0.0;
	vec3 stone = mix(stone_color, other_color, is_other);
	float px = max(fw.x, fw.y);
	if (design > 0) {
		stone = mix(stone, design_color, designed(w - design_at, px));
	}
	stone *= 1.0 + (hash21(id + 9.1) - 0.5) * 2.0 * uneven * near;
	float fine = 1.0 - smoothstep(0.004, 0.016, px);
	// Two sizes of grain, each gone before a pixel is as wide as its cell, and
	// wrapped: the hash turns to stripes past a few thousand cells.
	float small = 1.0 - smoothstep(0.002, 0.005, px);
	float large = 1.0 - smoothstep(0.007, 0.018, px);
	stone *= 1.0 + (hash21(mod(floor(q * 160.0), 512.0)) - 0.5) * 0.5 * speckle * small;
	stone *= 1.0 + (value_noise(mod(q * 50.0, 512.0)) - 0.5) * 0.3 * speckle * large;
	stone *= 1.0 + (value_noise(q * 14.0) - 0.5) * 0.16 * speckle * near;
	float lines_of_wood = value_noise(vec2(q.x * 1.5 + one * 40.0, q.y * 90.0));
	stone *= 1.0 + (lines_of_wood - 0.5) * 0.35 * grain * (1.0 - smoothstep(0.004, 0.01, fw.y));
	stone *= 1.0 + (value_noise(w * 1.7) - 0.5) * 0.08;

	vec3 col = stone;
	float stain = smoothstep(0.42, 0.85, value_noise(w * 0.3 + 4.0));
	col = mix(col, col * vec3(0.7, 0.68, 0.66), stain * 0.6 * grime);
	vec2 gum_cell = floor(w * 2.4);
	vec2 gum_p = fract(w * 2.4) - vec2(hash21(gum_cell), hash21(gum_cell + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.03, 0.045, length(gum_p))) * step(0.84, hash21(gum_cell + 7.7));
	col = mix(col, vec3(0.3, 0.29, 0.29), gum * 0.7 * grime * fine);
	col = mix(col, joint_color, gap * 0.85);

	// The edge of a piece is worn round, so low sun picks the courses out.
	vec2 worn = vec2(joint * 2.5 + 0.004);
	vec2 lean = sign(in_piece) * (1.0 - smoothstep(vec2(0.0), worn, to_edge)) * told;
	lean *= min(vec2(1.0), worn / fw) * 0.3;
	vec2 at = turned ? lean.yx : lean;
	vec3 n = normalize(vec3(at.x, 1.0, at.y));

	float matte = mix(mix(0.74, 0.86, hash21(id + 1.9)) - 0.28 * polish, 0.95, gap);
	float shine = 0.2;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
