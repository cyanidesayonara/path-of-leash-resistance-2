shader_type spatial;
// The panot de flor, Barcelona's pavement: a tile of pressed cement, its
// face flat and its flower pressed in. Four round petals on the diagonals,
// each a ring of groove, and a ring round a button over their inner ends.
// The measures are PoLR 1's (world/panot.gd). Every line is filtered to the
// pixel and settles into its own average far off, so nothing crawls.

uniform vec3 base_color : source_color = vec3(0.76, 0.72, 0.65);
uniform vec3 groove_color : source_color = vec3(0.46, 0.43, 0.39);
uniform vec3 grout_color : source_color = vec3(0.38, 0.36, 0.33);
// The real one is 0.2, which the play camera cannot make out.
uniform float tile_size = 0.3; // m
uniform float relief = 0.55; // how steep a groove's sides are
// Wear, 0..1: stains, gum, grit in the seams, tiles replaced or cracked.
uniform float grime : hint_range(0.0, 1.0) = 0.4;

// In tiles, from the tile's middle: the petals' middles (each way), the
// radius of a petal's groove and of the button's, half a groove's width,
// and half a joint's.
const float PETAL_AT = 0.1544;
const float PETAL_R = 0.1323;
const float CORE_R = 0.1045;
const float GROOVE = 0.0205;
const float JOINT = 0.011;
// How much of a tile its grooves and its joints cover, for the far off.
const float GROOVES_ALL = 0.140;
const float JOINTS_ALL = 0.044;

varying vec3 v_world_pos;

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

// The nearest groove's middle line: how far it is (x), and which way (yz).
vec3 flower(vec2 p) {
	float r = length(p);
	vec2 out_from = p / max(r, 1e-4);
	float core = r - CORE_R;
	vec2 q = abs(p) - PETAL_AT;
	float rq = length(q);
	float petal = rq - PETAL_R;
	// a petal's groove stops where it meets the button's
	if (r < CORE_R || abs(core) < abs(petal)) {
		return vec3(abs(core), out_from * sign(core));
	}
	vec2 way = q / max(rq, 1e-4) * sign(petal);
	return vec3(abs(petal), way * (step(0.0, p) * 2.0 - 1.0));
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

	vec3 f = flower(p);
	float fw_groove = max(length(vec2(dot(dx, f.yz), dot(dy, f.yz))), 1e-4);
	float groove = mix(GROOVES_ALL, covered(f.x, GROOVE, fw_groove), near);
	vec2 to_edge = 0.5 - abs(p);
	float joint_x = mix(JOINTS_ALL * 0.5, covered(to_edge.x, JOINT, fw_xz.x), told_apart(fw_xz.x));
	float joint_z = mix(JOINTS_ALL * 0.5, covered(to_edge.y, JOINT, fw_xz.y), told_apart(fw_xz.y));
	float joint = max(joint_x, joint_z);

	// Each tile its own shade of cement, and the stone's slow mottling.
	float tile_var = (hash21(cell) - 0.5) * 0.09 * (0.3 + 0.7 * near);
	float mottle = (value_noise(v_world_pos.xz * 2.4) - 0.5) * 0.06;
	float stone_mul = 1.0 + tile_var + mottle;

	// Wear: a few tiles swapped for plain grey or cracked across, broad
	// stains, gum, and grit packed into the grooves and joints.
	float swap = step(0.985, hash21(cell + 11.0)) * near * grime;
	groove *= 1.0 - step(0.985, hash21(cell + 11.0)) * near;
	vec3 col = mix(base_color * stone_mul, base_color * 0.84, swap);
	col = mix(col, groove_color * stone_mul, groove * (0.75 + 0.25 * grime));
	col = mix(col, grout_color, joint * 0.85);
	float crack_dir = hash21(cell + 2.0) * 6.28318;
	float crack = covered(abs(dot(p, vec2(cos(crack_dir), sin(crack_dir)))), 0.008, fw);
	crack *= step(0.97, hash21(cell + 5.0)) * near * grime;
	col = mix(col, grout_color * 0.8, crack);
	float stain = smoothstep(0.42, 0.85, value_noise(v_world_pos.xz * 0.3 + 4.0));
	col = mix(col, col * vec3(0.66, 0.63, 0.6), stain * 0.75 * grime);
	vec2 gum_cell = floor(v_world_pos.xz * 2.4);
	vec2 gum_p = fract(v_world_pos.xz * 2.4) - vec2(hash21(gum_cell), hash21(gum_cell + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.03, 0.045, length(gum_p))) * step(0.84, hash21(gum_cell + 7.7));
	col = mix(col, vec3(0.3, 0.29, 0.29), gum * 0.75 * grime * near);

	// A groove's sides fall away from the flat face to its middle, so the
	// low sun lights the far side and shades the near one.
	float sides = smoothstep(0.0, GROOVE * 0.6, f.x) * smoothstep(GROOVE * 1.5, GROOVE * 0.9, f.x);
	vec2 lean = -f.yz * sides * relief * near * min(1.0, GROOVE * 2.0 / fw_groove);
	vec3 n = normalize(vec3(lean.x, 1.0, lean.y));

	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.97, max(groove, joint));
	SPECULAR = 0.16;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
