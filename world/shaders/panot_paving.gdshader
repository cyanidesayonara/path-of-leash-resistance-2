shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// The panots, Barcelona's pavement: tiles of pressed cement, a flat face with
// its pattern pressed in. Four are drawn, measured off a photo of a real
// pavement: the flower (four round petals and a ring round a button that lies
// over them), three rings, four small rings, and four squares. A pavement is
// all one of them: the city does not mix them.
// Every line is filtered to the pixel and settles into its own average far
// off, so nothing crawls.

uniform vec3 base_color : source_color = vec3(0.76, 0.72, 0.65);
uniform vec3 groove_color : source_color = vec3(0.46, 0.43, 0.39);
uniform vec3 grout_color : source_color = vec3(0.38, 0.36, 0.33);
// Which tile this pavement is: 0 flower, 1 rings, 2 small rings, 3 squares.
uniform int kind : hint_range(0, 3) = 0;
// The real one is 0.2, which the play camera cannot make out.
uniform float tile_size = 0.3; // m
uniform float relief = 0.55; // how steep a groove's sides are
// Wear, 0..1: stains, gum, grit in the seams, tiles replaced or cracked.
uniform float grime : hint_range(0.0, 1.0) = 0.4;

// In tiles, from the tile's middle. A groove is the circle down its middle
// (_R) and half its width (_HALF).
const float PETAL_AT = 0.167;
const float PETAL_R = 0.1385;
const float PETAL_HALF = 0.036;
const float CORE_R = 0.154;
const float CORE_HALF = 0.031;
const float RINGS_FIRST = 0.091;
const float RINGS_EACH = 0.1;
const float RINGS_HALF = 0.028;
const float SMALL_AT = 0.245;
const float SMALL_R = 0.149;
const float SMALL_HALF = 0.029;
const float CROSS_HALF = 0.028;
// Half a joint: the edge is chamfered, with the gap at the foot of it.
const float JOINT = 0.03;
const float GAP = 0.007;
// How much of a tile its grooves and its joints cover, for the far off.
const float FLOWER_ALL = 0.239;
const float RINGS_ALL = 0.202;
const float SMALL_ALL = 0.326;
const float SQUARES_ALL = 0.109;
const float JOINTS_ALL = 0.116;

// How deep a groove is, and the longest shadow its edge throws, in tiles.
const float GROOVE_DEPTH = 0.028;
const float SHADOW_MOST = 0.045;

varying vec3 v_world_pos;
// For light(): where in its tile the pixel is, how much of the pixel is
// groove, and a pixel's width in tiles across it.
varying vec2 v_in_tile;
varying float v_groove;
varying float v_fw;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth bilinear value noise (no pixel-grid aliasing).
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

// A groove: how far its middle line is (x), which way (yz), half its width (w).
vec4 circle(vec2 p, float radius, float half_wide) {
	float r = length(p);
	float d = r - radius;
	return vec4(abs(d), p / max(r, 1e-4) * (d < 0.0 ? -1.0 : 1.0), half_wide);
}

// The one of two grooves `p` is deeper in, or nearer to.
vec4 nearer(vec4 a, vec4 b) {
	return a.x - a.w < b.x - b.w ? a : b;
}

vec4 cross_groove(vec2 p) {
	vec2 q = abs(p);
	vec2 way = q.x < q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
	return vec4(min(q.x, q.y), way, CROSS_HALF);
}

vec4 flower(vec2 p) {
	vec4 core = circle(p, CORE_R, CORE_HALF);
	if (length(p) < CORE_R) {
		return core;
	}
	vec2 side = step(0.0, p) * 2.0 - 1.0;
	return nearer(core, circle(p - side * PETAL_AT, PETAL_R, PETAL_HALF));
}

vec4 rings(vec2 p) {
	float which = clamp(round((length(p) - RINGS_FIRST) / RINGS_EACH), 0.0, 2.0);
	return circle(p, RINGS_FIRST + which * RINGS_EACH, RINGS_HALF);
}

vec4 small_rings(vec2 p) {
	vec2 side = step(0.0, p) * 2.0 - 1.0;
	return nearer(cross_groove(p), circle(p - side * SMALL_AT, SMALL_R, SMALL_HALF));
}

// How much of a pixel `fw` wide a line `half_wide` covers at `d` from it.
float covered(float d, float half_wide, float fw) {
	float soft = max(fw, half_wide * 0.4) * 0.5;
	return clamp((half_wide + soft - d) / (2.0 * soft), 0.0, 1.0) * min(1.0, half_wide * 2.0 / fw);
}

// 1 while a pixel `fw` tiles wide can still tell a tile's lines apart.
float told_apart(float fw) {
	return 1.0 - smoothstep(0.22, 0.6, fw);
}

vec4 groove_of(vec2 p) {
	if (kind == 0) {
		return flower(p);
	}
	return kind == 1 ? rings(p) : kind == 2 ? small_rings(p) : cross_groove(p);
}

float grooves_all() {
	if (kind == 0) {
		return FLOWER_ALL;
	}
	return kind == 1 ? RINGS_ALL : kind == 2 ? SMALL_ALL : SQUARES_ALL;
}

void vertex() {
	v_world_pos = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 tiled = v_world_pos.xz / tile_size;
	vec2 cell = floor(tiled);
	vec2 p = fract(tiled) - 0.5;
	// A pixel's width in tiles along x and z, and across each groove: at a
	// glancing view it is long one way and short the other.
	vec2 dx = dFdx(tiled);
	vec2 dy = dFdy(tiled);
	vec2 fw_xz = max(vec2(length(vec2(dx.x, dy.x)), length(vec2(dx.y, dy.y))), 1e-4);
	float fw = max(fw_xz.x, fw_xz.y);
	float near = told_apart(fw);

	vec4 f = groove_of(p);
	float fw_groove = max(length(vec2(dot(dx, f.yz), dot(dy, f.yz))), 1e-4);
	float groove = mix(grooves_all(), covered(f.x, f.w, fw_groove), near);
	vec2 to_edge = 0.5 - abs(p);
	vec2 told = vec2(told_apart(fw_xz.x), told_apart(fw_xz.y));
	float joint_x = mix(JOINTS_ALL * 0.5, covered(to_edge.x, JOINT, fw_xz.x), told.x);
	float joint_z = mix(JOINTS_ALL * 0.5, covered(to_edge.y, JOINT, fw_xz.y), told.y);
	float joint = max(joint_x, joint_z);
	float gap = max(covered(to_edge.x, GAP, fw_xz.x) * told.x, covered(to_edge.y, GAP, fw_xz.y) * told.y);

	// Each tile its own shade of cement, and the stone's slow mottling.
	float tile_var = (hash21(cell) - 0.5) * 0.09 * (0.3 + 0.7 * near);
	float mottle = (value_noise(v_world_pos.xz * 2.4) - 0.5) * 0.06;
	float stone_mul = 1.0 + tile_var + mottle;

	// Dust lies in the grooves, so their floor is hardly darker than the face;
	// what draws them is the shadow of their edge (light()).
	vec3 stone = base_color * stone_mul;
	vec3 col = mix(stone, mix(stone, groove_color, 0.5 + 0.2 * grime), groove);
	col = mix(col, mix(stone, groove_color, 0.45), joint);
	col = mix(col, grout_color, gap * 0.9);
	float crack_dir = hash21(cell + 2.0) * 6.28318;
	float crack = covered(abs(dot(p, vec2(cos(crack_dir), sin(crack_dir)))), 0.008, fw);
	crack *= step(0.97, hash21(cell + 5.0)) * near * grime;
	col = mix(col, grout_color * 0.8, crack);
	col = worn(col, v_world_pos.xz, grime);
	vec2 gum_cell = floor(v_world_pos.xz * 2.4);
	vec2 gum_p = fract(v_world_pos.xz * 2.4) - vec2(hash21(gum_cell), hash21(gum_cell + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.03, 0.045, length(gum_p))) * step(0.84, hash21(gum_cell + 7.7));
	col = mix(col, vec3(0.3, 0.29, 0.29), gum * 0.75 * grime * near);

	// A groove's sides fall away from the flat face to its floor, so the low
	// sun lights the far side and shades the near one. So do a tile's edges.
	float sides = smoothstep(f.w * 0.3, f.w * 0.7, f.x) * smoothstep(f.w * 1.25, f.w * 0.9, f.x);
	vec2 lean = -f.yz * sides * min(1.0, f.w * 2.0 / fw_groove);
	vec2 chamfer = smoothstep(vec2(JOINT), vec2(JOINT * 0.6), to_edge) * told;
	lean += sign(p) * chamfer * min(vec2(1.0), JOINT / fw_xz) * 0.7;
	lean *= relief * near;
	vec3 n = normalize(vec3(lean.x, 1.0, lean.y));

	v_in_tile = p;
	v_groove = groove * near;
	v_fw = fw_groove;
	float matte = mix(0.88, 0.97, max(groove, joint));
	float shine = 0.16;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

// Plain matte light, and in a groove the shadow of the edge toward the sun:
// it says pressed in where a dark line on both sides would say raised.
void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0);
	if (LIGHT_IS_DIRECTIONAL && v_groove > 0.01) {
		vec3 to_sun = (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
		vec2 reach = to_sun.xz * GROOVE_DEPTH / max(to_sun.y, 0.05);
		reach *= min(1.0, SHADOW_MOST / max(length(reach), 1e-4));
		vec4 there = groove_of(v_in_tile + reach);
		lit *= 1.0 - 0.75 * v_groove * (1.0 - covered(there.x, there.w, v_fw));
	}
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
