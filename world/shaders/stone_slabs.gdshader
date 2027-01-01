shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// Old-town paving (docs/specs/barri-style.md): big sandstone slabs in
// courses of varying length, joints packed with dark grit, edges worn round,
// the stone polished where feet go and stained everywhere else: gum, spills,
// drain streaks and the odd slab replaced in a paler stone.

uniform vec3 stone_color : source_color = vec3(0.66, 0.61, 0.53);
uniform vec3 joint_color : source_color = vec3(0.24, 0.22, 0.20);
uniform float course = 0.6; // m, depth of a row of slabs
uniform float grime : hint_range(0.0, 1.0) = 0.8;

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
	float fw = max(length(fwidth(w / course)), 0.001);
	float aa = clamp(fw * 0.9, 0.004, 0.12);
	float detail = 1.0 - smoothstep(0.2, 0.6, fw);

	// Rows along x; each row cut into slabs of 1-2 courses long.
	float row = floor(w.y / course);
	float ry = fract(w.y / course);
	float len = course * (1.0 + floor(hash21(vec2(row, 1.7)) * 2.0 + 0.5) * 0.5);
	float shift = hash21(vec2(row, 5.3)) * len;
	float sx = (w.x + shift) / len;
	float slab_i = floor(sx);
	float rx = fract(sx);
	vec2 id = vec2(slab_i, row);
	float r = hash21(id);

	// Joints: a gritty gap with worn, rounded slab edges.
	vec2 edge_d = vec2(min(rx, 1.0 - rx) * len, min(ry, 1.0 - ry) * course);
	float e = min(edge_d.x, edge_d.y);
	float joint = (1.0 - smoothstep(0.008 - aa * 0.1, 0.02 + aa * 0.2, e)) * detail;
	float bevel = (1.0 - smoothstep(0.02, 0.07, e)) * detail;

	vec3 col = stone_color * (0.76 + 0.36 * r);
	col *= mix(vec3(1.04, 0.99, 0.92), vec3(0.94, 0.97, 1.02), hash21(id + 9.1));
	float replaced = step(0.94, hash21(id + 3.0));
	col = mix(col, stone_color * vec3(1.12, 1.1, 1.06), replaced);
	float grain = value_noise(w * 9.0) - 0.5;
	col *= 1.0 + grain * 0.08 * detail;

	// Wear: broad stains, foot-polished lanes, gum, joint grime.
	float stain = smoothstep(0.42, 0.8, value_noise(w * 0.35 + r * 3.0));
	float damp = smoothstep(0.5, 0.75, value_noise(w * 0.09 + 21.0));
	float lane = smoothstep(0.35, 0.65, value_noise(w * 0.08));
	vec2 gum_cell = floor(w * 2.2);
	vec2 gum_p = fract(w * 2.2) - vec2(hash21(gum_cell), hash21(gum_cell + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.035, 0.05, length(gum_p))) * step(0.82, hash21(gum_cell + 7.7)) * detail;
	col = worn(col, w, grime);
	col = mix(col, col * vec3(0.72, 0.72, 0.74), damp * 0.5 * grime);
	col = mix(col, col * 0.82, bevel * 0.5 * grime);
	col = mix(col, vec3(0.28, 0.27, 0.27), gum * 0.8 * grime);
	col = mix(col, joint_color, joint);

	float matte = mix(0.9, 0.62, lane * (1.0 - stain)) + joint * 0.08;
	float shine = 0.22;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
	// Bevelled edges lean the normal toward the joint for raking light.
	vec2 to_edge = vec2(rx < 0.5 ? -1.0 : 1.0, ry < 0.5 ? -1.0 : 1.0);
	vec2 tilt = edge_d.x < edge_d.y ? vec2(to_edge.x, 0.0) : vec2(0.0, to_edge.y);
	vec3 n = normalize(vec3(tilt.x * bevel * 0.35, 1.0, tilt.y * bevel * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
