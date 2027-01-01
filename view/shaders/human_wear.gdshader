shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "cloth.gdshaderinc"
// What your human wears, and their hair (docs/specs/human-body.md, What they wear): the
// crowd's own cloth and locks, seen closer. COLOR darkens the hollows. Cloth is drawn by
// where it lies on the body at rest: on the skinned body HumanWear.rested keeps that in
// UV and UV2, for the vertex itself has been moved by the bones.

const int HOODIE = 0, RIB = 1, TROUSERS = 2, HAIR = 3;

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

vec3 hoodie(vec3 col, vec3 p, float px, inout float h) {
	vec2 arm = on_arm(p);
	bool sleeve = abs(p.x) > 0.165 && arm.x > 0.02;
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

vec3 trousers(vec3 col, vec3 p, float px, inout float h) {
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
	} else if (what == TROUSERS) {
		col = trousers(col, p, px, h);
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
