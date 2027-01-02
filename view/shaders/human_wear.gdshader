shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "cloth.gdshaderinc"
// What your human wears, and their hair (docs/specs/human-body.md, What they wear): the
// crowd's own cloth and locks, seen closer. COLOR darkens the hollows. Cloth is drawn by
// where it lies on the body at rest: on the skinned body HumanWear.rested keeps that in
// UV and UV2, for the vertex itself has been moved by the bones.

const int HOODIE = 0, RIB = 1, JEANS = 2, HAIR = 3, TEE = 4, STRIPES = 5, SWEATER = 6;
const int SHIRT = 7, JACKET = 8, SWEATS = 9, SHORTS = 10, SKIRT = 11;
const vec3 CREAM = vec3(0.86, 0.82, 0.73);

uniform vec3 color : source_color = vec3(0.24, 0.45, 0.78);
uniform int what = 0;
uniform bool rested = false;
uniform vec3 middle = vec3(0.0, 0.2, 0.01);  // m, of the head the hair is on
uniform float rim = 0.12;

const float ELBOW = 0.22, KNEE_Y = 0.38, LEG_X = 0.078;
const vec3 SHOULDER = vec3(0.15, 1.115, 0.005);

varying vec3 v_rest;
varying vec3 v_seen;

void vertex() {
	v_rest = rested ? vec3(UV, UV2.x) : VERTEX;
	v_seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float within(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

// How far down the arm, and round it; the arms are held out a little at rest.
vec2 on_arm(vec3 p) {
	vec3 q = vec3(abs(p.x), p.yz) - SHOULDER;
	vec2 down = vec2(0.536, -0.844);
	return vec2(dot(q.xy, down), atan(q.z, dot(q.xy, vec2(0.844, 0.536))));
}

// The sleeve, and not the side of the body it hangs beside.
bool on_sleeve(vec3 p, float along) {
	float off = dot(vec2(abs(p.x), p.y) - SHOULDER.xy, vec2(0.844, 0.536));
	return abs(p.x) > 0.165 && along > 0.02 && off > -0.074;
}

vec3 hoodie(vec3 col, vec3 p, float px, inout float h) {
	vec2 arm = on_arm(p);
	bool sleeve = on_sleeve(p, arm.x);
	vec2 q = sleeve ? vec2(arm.y * 0.05, arm.x) : vec2(atan(p.x, -p.z) * 0.14, p.y);
	col *= 1.0 + 1.5 * weave(q, JERSEY, px) + 0.5 * weave(q * 1.3, LINEN, px);
	float line = max(px, 0.0014);
	float seam = 0.0;
	if (sleeve) {
		float run = arm.x * 88.0 + 1.7 * sin(arm.y * 2.0);
		float there = exp(-pow((arm.x - ELBOW) / 0.055, 2.0)) + 0.7 * smoothstep(0.36, 0.44, arm.x);
		h += 0.0034 * there * sin(run) * (0.65 + 0.35 * sin(arm.y * 3.0));
	} else {
		float there = 0.9 * smoothstep(0.84, 0.72, p.y);
		h += 0.003 * there * sin(p.y * 84.0 + 1.8 * sin(q.x * 16.0));
		seam = within(abs(p.z - 0.01) - line, px) * 0.6;
		if (p.z < 0.0) {
			// one big pocket for both hands
			vec2 b = vec2(abs(p.x), p.y - 0.8);
			float pocket = max(b.x - 0.112 + max(b.y, 0.0) * 0.6, abs(b.y) - 0.06);
			seam = max(seam, within(abs(pocket) - line, px));
			seam = max(seam, within(abs(pocket + 0.007) - line * 0.6, px) * 0.5);
			h += 0.005 * within(pocket, 0.005);
		}
	}
	h -= 0.0014 * seam;
	return col * (1.0 - 0.4 * seam);
}

vec3 jeans(vec3 col, vec3 p, float px, inout float h) {
	float side = abs(p.x) - LEG_X;
	vec2 q = vec2(atan(side, -p.z) * 0.06, p.y);
	col *= 1.0 + weave(q, DENIM, px);
	// worn paler on the thighs
	col *= p.z < 0.0 ? 1.0 + 0.28 * exp(-pow((p.y - 0.46) / 0.13, 2.0)) * exp(-side * side / 0.0013) : 1.0;
	float there = exp(-pow((p.y - KNEE_Y) / 0.06, 2.0)) + smoothstep(0.19, 0.1, p.y) + 0.7 * smoothstep(0.54, 0.64, p.y);
	h += 0.0034 * there * sin(p.y * 78.0 + 2.0 * sin(atan(side, -p.z) * 1.5)) * (0.6 + 0.4 * sin(q.x * 50.0));
	float line = max(px, 0.0013);
	vec2 b = vec2(abs(side - 0.002) - 0.036, abs(p.y - 0.6) - 0.038);
	float mark = within(abs(p.z + 0.004) - line, px) * step(0.03, side);
	mark = max(mark, p.z > 0.02 ? within(abs(max(b.x, b.y)) - line, px) : 0.0);
	mark = max(mark, p.z < -0.02 ? within(abs(side - 0.018 - (0.68 - p.y) * 0.45) - line, px) * step(0.59, p.y) : 0.0);
	mark = max(mark, within(abs(p.y - 0.115) - line, px));
	h -= 0.0014 * mark;
	return mix(col, col * 1.15 + vec3(0.13, 0.07, 0.01), 0.7 * mark);
}

// Every other top: its cloth, its pattern and where it is sewn.
vec3 top(vec3 col, vec3 p, float px, inout float h) {
	vec2 arm = on_arm(p);
	bool sleeve = on_sleeve(p, arm.x);
	vec2 q = sleeve ? vec2(arm.y * 0.05, arm.x) : vec2(atan(p.x, -p.z) * 0.14, p.y);
	float line = max(px, 0.0013);
	float seam = 0.0;
	// creases under the arms, at the elbow and over the belt
	float there = sleeve ? exp(-pow((arm.x - ELBOW) / 0.06, 2.0)) : 0.8 * smoothstep(0.82, 0.68, p.y);
	h += 0.003 * there * sin(q.y * 86.0 + 1.8 * sin(q.x * 18.0));
	if (what == SWEATER) {
		// stitches like a row of little leaves, and two cables down the front
		float knit = 1.0 - smoothstep(0.002, 0.007, px);
		vec2 s = vec2(q.x * 74.0, q.y * 96.0);
		float leaf = abs(fract(s.x) - 0.5) * 2.0;
		float stitch = sin((s.y + leaf * 0.9) * TAU);
		h += 0.0016 * knit * stitch;
		col *= 1.0 + knit * (0.13 * stitch - 0.16 * pow(leaf, 6.0));
		if (!sleeve && p.z < 0.0) {
			float x = abs(p.x) - 0.055;
			float twist = sin(p.y * 62.0);
			float cable = max(exp(-pow((x - 0.011 * twist) / 0.008, 2.0)), exp(-pow((x + 0.011 * twist) / 0.008, 2.0)));
			h += 0.004 * cable;
			col *= 0.94 + 0.14 * cable;
		}
		return col;
	}
	if (what == SHIRT) {
		// three widths of check, woven both ways
		vec2 k = q / vec2(0.05, 0.05);
		vec2 wide = smoothstep(0.24, 0.26 , abs(fract(k) - 0.5));
		vec2 thin = vec2(within(abs(fract(k.x) - 0.5) - 0.03, px * 20.0), within(abs(fract(k.y) - 0.5) - 0.03, px * 20.0));
		col *= 1.12 - 0.3 * (wide.x + wide.y);
		col = mix(col, CREAM, 0.3 * (thin.x + thin.y));
		col *= 1.0 + weave(q, TWILL, px);
	} else if (what == STRIPES) {
		float band_ = smoothstep(-px, px, abs(fract(q.y / 0.042) - 0.5) * 0.042 - 0.0105);
		col = mix(col, CREAM, sleeve || p.y < 1.1 ? band_ : 0.0);
		col *= 1.0 + 1.5 * weave(q, JERSEY, px);
	} else if (what == JACKET) {
		col *= 1.0 + weave(q, DENIM, px);
		float x = abs(p.x);
		if (!sleeve && p.z < 0.0) {
			vec2 b = vec2(abs(x - 0.108) - 0.033, abs(p.y - 0.985) - 0.036 - 0.01 * smoothstep(0.03, 0.0, abs(x - 0.108)));
			float pocket = max(b.x, b.y);
			seam = within(abs(pocket) - line, px);
			seam = max(seam, within(abs(p.y - 1.0) - line, px) * step(pocket, 0.0));
			seam = max(seam, within(abs(x - 0.085 - (p.y - 0.72) * 0.08) - line, px) * step(p.y, 0.945) * step(0.72, p.y));
			h += 0.002 * within(pocket, 0.003);
		}
		seam = max(seam, sleeve ? 0.0 : within(abs(p.y - 1.045) - line, px) * step(0.0, p.z));
		h -= 0.0014 * seam;
		return mix(col, col * 1.15 + vec3(0.13, 0.08, 0.02), 0.7 * seam);
	} else {
		col *= 1.0 + 1.5 * weave(q, JERSEY, px) + 0.4 * weave(q * 1.3, LINEN, px);
		if (what == TEE && !sleeve && p.z < 0.0) {
			// a paw on the chest, washed many times
			vec2 c = vec2(p.x, p.y - 0.985);
			float paw = length(c * vec2(0.9, 1.1)) - 0.024;
			paw = min(paw, length(vec2(abs(c.x) - 0.013, c.y - 0.041)) - 0.0105);
			paw = min(paw, length(vec2(abs(c.x) - 0.035, c.y - 0.024)) - 0.0095);
			col = mix(col, CREAM, 0.8 * within(paw, px) * (0.8 + 0.3 * soft(c * 260.0)));
		}
	}
	if (sleeve && what != SHIRT) {
		seam = within(abs(arm.x - 0.122) - line * 0.7, px);
	} else if (!sleeve && what != SHIRT) {
		seam = within(abs(p.y - 0.634) - line * 0.7, px);
	}
	h -= 0.0012 * seam;
	return col * (1.0 - 0.3 * seam);
}

// Sweatpants, shorts and a skirt.
vec3 bottoms(vec3 col, vec3 p, float px, inout float h) {
	float side = abs(p.x) - LEG_X;
	float turn = what == SKIRT ? atan(p.x, -p.z) * 0.2 : atan(side, -p.z) * 0.07;
	vec2 q = vec2(turn, p.y);
	float line = max(px, 0.0013);
	float mark = 0.0;
	if (what == SWEATS) {
		col *= 1.0 + 1.6 * weave(q, JERSEY, px) + 0.4 * weave(q * 1.2, LINEN, px);
		float there = exp(-pow((p.y - KNEE_Y) / 0.07, 2.0)) + smoothstep(0.22, 0.12, p.y) + 0.7 * smoothstep(0.54, 0.64, p.y);
		h += 0.0036 * there * sin(p.y * 66.0 + 2.0 * sin(q.x * 22.0));
		float stripe = step(0.02, side) * step(p.y, 0.62);
		col = mix(col, CREAM, stripe * max(within(abs(p.z + 0.012) - 0.0045, px), within(abs(p.z - 0.008) - 0.0045, px)));
		float rib = within(0.0, px) * step(p.y, 0.128) * sin(q.x * 560.0) * (1.0 - smoothstep(0.0015, 0.004, px));
		h += 0.001 * rib;
		return col * (1.0 + 0.08 * rib);
	}
	col *= 1.0 + weave(q, what == SKIRT ? DENIM : TWILL, px);
	float hem = what == SKIRT ? 0.424 : 0.45;
	mark = within(abs(p.y - hem) - line, px);
	if (what == SHORTS) {
		h += 0.003 * smoothstep(0.56, 0.64, p.y) * sin(p.y * 78.0 + 2.0 * sin(q.x * 20.0));
		vec2 b = vec2(abs(side - 0.002) - 0.034, abs(p.y - 0.6) - 0.034);
		mark = max(mark, p.z > 0.02 ? within(abs(max(b.x, b.y)) - line, px) : 0.0);
		mark = max(mark, p.z < -0.02 ? within(abs(side - 0.018 - (0.68 - p.y) * 0.45) - line, px) * step(0.59, p.y) : 0.0);
		mark = max(mark, within(abs(p.z + 0.004) - line, px) * step(0.03, side));
	} else {
		// buttons all the way down the front, two pockets
		float front = step(p.z, 0.0);
		mark = max(mark, front * within(abs(abs(p.x) - 0.014) - line, px));
		vec2 b = vec2(abs(abs(p.x) - 0.1) - 0.034, abs(p.y - 0.585) - 0.032);
		mark = max(mark, front * within(abs(max(b.x, b.y)) - line, px));
		float stud = length(vec2(p.x, (fract(p.y / 0.052) - 0.5) * 0.052)) - 0.0068;
		col = mix(col, CREAM, front * within(stud, px));
		h += 0.003 * front * within(stud, 0.002);
	}
	h -= 0.0014 * mark;
	return mix(col, col * 1.15 + vec3(0.1, 0.06, 0.02), 0.6 * mark);
}

void fragment() {
	vec3 p = v_rest;
	float px = max(length(vec2(dFdx(p.x), dFdy(p.x))) + length(vec2(dFdx(p.y), dFdy(p.y))), 1e-5) * 0.5;
	vec3 col = color;
	float h = 0.0;
	ROUGHNESS = 0.85;
	if (what == HOODIE) {
		col = hoodie(col, p, px, h);
	} else if (what == RIB) {
		vec2 arm = on_arm(p);
		float round_it = abs(p.x) > 0.2 ? arm.y * 0.05 : atan(p.x, -p.z) * 0.14;
		float rib = sin(round_it * 620.0) * (1.0 - smoothstep(0.0015, 0.004, px));
		h = 0.0012 * rib;
		col *= 0.9 + 0.1 * rib;
	} else if (what == JEANS) {
		col = jeans(col, p, px, h);
	} else if (what >= SWEATS) {
		col = bottoms(col, p, px, h);
	} else if (what >= TEE) {
		col = top(col, p, px, h);
	} else {
		col = locks(col, p - middle, px, 0.4, h);
		ROUGHNESS = 0.55;
	}
	NORMAL = raised(NORMAL, v_seen, h);
	ALBEDO = col * COLOR.rgb;
	RIM = rim;
	RIM_TINT = 0.75;
	SPECULAR = 0.35;
}
