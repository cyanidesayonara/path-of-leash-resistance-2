shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// Barcelona street asphalt (docs/ART_DIRECTION.md, Streets): warm slate
// tarmac with aggregate grain, polished wheel tracks, patched repairs,
// pale concrete gutters at both kerbs, a dashed lane line, a mid-block
// zebra crossing and cast-iron manhole covers. Laid out in the road box's
// own space: x runs along the road, z across it; `half_size` is the box's
// half extents, set per instance by the builder.

uniform vec3 asphalt_color : source_color = vec3(0.26, 0.27, 0.30);
// Oil, dust and spills (worn.gdshaderinc), 0 to 1.
uniform float grime : hint_range(0.0, 1.0) = 0.5;
uniform vec3 paint_color : source_color = vec3(0.93, 0.91, 0.85);
uniform vec3 gutter_color : source_color = vec3(0.62, 0.61, 0.58);
uniform vec3 iron_color : source_color = vec3(0.17, 0.16, 0.16);
// The gutter's width, m.
uniform float gutter = 0.35;
// A lane line's dash and gap, m; and a painted line's width.
uniform float dash = 3.0;
uniform float gap = 4.5;
uniform float line_width = 0.12;
// Roads at least this wide get a lane line; segments at least this long a zebra.
uniform float lane_min_width = 5.5;
uniform float zebra_min_length = 30.0;
// Manhole covers: one this often along the road, this radius.
uniform float manhole_every = 17.0;
uniform float manhole_radius = 0.32;

instance uniform vec3 half_size = vec3(10.0, 0.1, 3.5);

varying vec3 v_local;
varying vec3 v_world;
varying float v_top;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 1 inside a band |x| < w, antialiased over a pixel.
float band(float x, float w) {
	float aa = max(fwidth(x), 1e-4);
	return 1.0 - smoothstep(w - aa, w + aa, abs(x));
}

// The same over a repeating coordinate: `aa` comes from the smooth one, as
// fwidth across a fract() jump would smear a seam.
float band_aa(float x, float w, float aa) {
	aa = max(aa, 1e-4);
	return 1.0 - smoothstep(w - aa, w + aa, abs(x));
}

void vertex() {
	v_local = VERTEX;
	v_world = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
	v_top = step(0.5, NORMAL.y);
}

void fragment() {
	vec2 w = v_world.xz;
	float along = v_local.x + half_size.x;  // 0 at the segment's start
	float across = v_local.z;  // 0 on the centre line
	float edge = half_size.z - abs(across);  // distance to the nearer kerb

	// Tarmac: fine aggregate, broad tonal drift, wear in the wheel paths.
	float px = max(length(dFdx(w)), length(dFdy(w)));
	float grain = (hash21(mod(floor(w * 24.0), 512.0)) - 0.5) * 0.07;
	grain *= 1.0 - smoothstep(0.015, 0.04, px);
	float drift = (noise(w * 0.18) - 0.5) * 0.10;
	vec3 col = asphalt_color * (1.0 + grain + drift);
	float lane = half_size.z * 0.5;
	float track = band(abs(across) - lane, 0.55) * 0.5 + band(abs(across) - lane, 0.25) * 0.5;
	track *= half_size.z > 2.4 ? 1.0 : 0.0;
	col *= 1.0 - track * 0.09 * (0.6 + 0.4 * noise(w * vec2(0.4, 3.0)));
	float rough = 0.93 - track * 0.12;

	// Patched repairs: darker, crisper rectangles on a 7 m grid.
	vec2 cell = floor(vec2(along / 7.0, across / 2.2));
	float pick = hash21(cell + 3.7);
	if (pick > 0.78) {
		vec2 f = vec2(fract(along / 7.0), fract(across / 2.2));
		vec2 lo = vec2(0.15, 0.1) + hash21(cell + 1.3) * 0.2;
		vec2 hi = lo + vec2(0.35, 0.55) + hash21(cell + 9.1) * 0.15;
		float aa = fwidth(f.x) * 2.0;
		float inside = smoothstep(lo.x - aa, lo.x + aa, f.x) * (1.0 - smoothstep(hi.x - aa, hi.x + aa, f.x));
		inside *= smoothstep(lo.y - aa, lo.y + aa, f.y) * (1.0 - smoothstep(hi.y - aa, hi.y + aa, f.y));
		col = mix(col, asphalt_color * 0.82, inside * 0.85);
	}

	// Concrete gutters at both kerbs, with a joint every 1.5 m.
	float gut = 1.0 - smoothstep(gutter - 0.02, gutter + 0.02, edge);
	float joint = band_aa(fract(along / 1.5) - 0.5, 0.48, fwidth(along / 1.5));
	vec3 gcol = gutter_color * (1.0 + grain * 0.6) * mix(0.82, 1.0, joint);
	col = mix(col, gcol, gut);

	// Paint: a dashed lane line on wide roads, worn where the wheels cross.
	float paint = 0.0;
	float mid = abs(along - half_size.x);
	bool zebra = half_size.x * 2.0 >= zebra_min_length;
	if (half_size.z * 2.0 >= lane_min_width && !(zebra && mid < 4.5)) {
		float on = step(fract(along / (dash + gap)), dash / (dash + gap));
		paint = max(paint, band(across, line_width * 0.5) * on);
	}
	// A zebra crossing mid-block: stripes running along the road.
	if (zebra) {
		float in_x = band(mid, 2.0);
		float stripes = band_aa(fract(across + 0.25) - 0.5, 0.25, fwidth(across));
		float inside = step(gutter + 0.25, edge);
		paint = max(paint, in_x * stripes * inside);
		// a give-way line each side of it
		paint = max(paint, band(mid - 3.2, 0.1) * step(0.0, across) * inside);
		paint = max(paint, band(mid - 3.2, 0.1) * step(across, 0.0) * inside);
	}
	float wear = mix(0.55, 1.0, noise(w * 6.0)) * (1.0 - track * 0.35);
	col = mix(col, paint_color, clamp(paint * wear, 0.0, 1.0) * 0.92);
	rough = mix(rough, 0.6, paint);

	col = worn(col, w, grime);
	// what engines drip, in the middle of each lane
	float drip = band(abs(across) - lane, 0.3) * smoothstep(0.45, 0.8, noise(vec2(along * 0.5, 3.0)));
	col *= 1.0 - 0.16 * drip * (0.5 + noise(w * 5.0));

	// Manhole covers: a ring, a cast grid and a darker rim.
	float k = floor(along / manhole_every);
	float side = hash21(vec2(k, 2.0)) > 0.5 ? 1.0 : -1.0;
	vec2 hole = vec2((k + 0.5) * manhole_every, side * half_size.z * 0.45);
	vec2 d = vec2(along, across) - hole;
	float r = length(d);
	if (half_size.x * 2.0 > manhole_every * 0.5 && abs(mid) > 4.0) {
		float lid = band(r, manhole_radius);
		float grid = band_aa(fract(d.x * 7.0) - 0.5, 0.18, fwidth(d.x * 7.0));
		grid += band_aa(fract(d.y * 7.0) - 0.5, 0.18, fwidth(d.y * 7.0));
		vec3 icol = iron_color * (1.0 + clamp(grid, 0.0, 1.0) * 0.35);
		icol = mix(icol, iron_color * 0.6, band(r - manhole_radius + 0.03, 0.03));
		col = mix(col, icol, lid);
		rough = mix(rough, 0.55, lid);
	}

	// Only the top face carries the street; the sides read as kerb shadow.
	col = mix(asphalt_color * 0.7, col, v_top);
	float matte = rough;
	float shine = 0.5;
	rain_on(v_world.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
