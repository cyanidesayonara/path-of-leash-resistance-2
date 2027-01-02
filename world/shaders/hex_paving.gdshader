shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// The Eixample's hexagonal panot (docs/specs/barri-style.md, Ground): the
// grey-green hexagonal tile of the Passeig de Gracia, each with a three-fold
// relief of sea shapes round its centre, laid in a honeycomb with tight dark
// joints; worn smooth in the walking lanes, stained and gummed elsewhere.

uniform vec3 base_color : source_color = vec3(0.56, 0.6, 0.57);
uniform vec3 joint_color : source_color = vec3(0.26, 0.27, 0.26);
uniform float tile = 0.42; // m across the flats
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

// The nearest hex centre to p (pointy-top grid, unit distance between
// centres), as xy = offset from it, zw = the cell's id.
vec4 hex_cell(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	return dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, c.xy) : vec4(h.zw, c.zw + 0.5);
}

void vertex() {
	v_world_pos = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 w = v_world_pos.xz;
	vec2 p = w / tile;
	float fw = max(length(fwidth(p)), 0.001);
	float detail = 1.0 - smoothstep(0.15, 0.5, fw);
	vec4 hc = hex_cell(p);
	vec2 q = hc.xy;
	vec2 id = hc.zw;
	// Distance to the hexagon's edge (0.5 at a flat).
	vec2 a = abs(q);
	float edge = 0.5 - max(dot(a, vec2(0.5, 0.8660254)), a.x);
	float joint = (1.0 - smoothstep(0.012, 0.03 + fw * 0.5, edge)) * detail;
	// Three-fold relief: curls round the centre, a raised rim inside the edge.
	float r = length(q);
	float ang = atan(q.y, q.x);
	float curl = sin(ang * 3.0 + r * 14.0) * smoothstep(0.42, 0.1, r);
	float rim = smoothstep(0.06, 0.03, abs(edge - 0.07));
	float relief = (curl * 0.5 + 0.5) * 0.6 + rim * 0.4;
	float shade = mix(0.9, 1.08, relief * detail);
	float t = hash21(id);
	vec3 col = base_color * shade * (0.92 + 0.14 * t);
	col *= mix(vec3(1.02, 1.0, 0.97), vec3(0.96, 1.0, 1.03), hash21(id + 4.2));
	// Wear: stains, damp, gum and the odd tile replaced in a paler grey.
	float lane = smoothstep(0.35, 0.65, value_noise(w * 0.07 + 3.0));
	vec2 gc = floor(w * 2.4);
	vec2 gp = fract(w * 2.4) - vec2(hash21(gc), hash21(gc + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.035, 0.05, length(gp))) * step(0.84, hash21(gc + 7.7)) * detail;
	col = mix(col, base_color * vec3(1.12, 1.12, 1.1), step(0.95, hash21(id + 9.0)));
	col = worn(col, w, grime);
	col = mix(col, vec3(0.3, 0.3, 0.3), gum * 0.8 * grime);
	col = mix(col, joint_color, joint);
	float matte = mix(0.88, 0.6, lane) + joint * 0.08;
	float shine = 0.25;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
	vec2 g = vec2(cos(ang * 3.0 + r * 14.0), 0.0) * 0.25 * smoothstep(0.42, 0.1, r) * detail;
	vec3 n = normalize(vec3(g.x * q.x, 1.0, g.x * q.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
