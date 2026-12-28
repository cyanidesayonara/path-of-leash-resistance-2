shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// What lies flat on a street in use (docs/specs/street-life.md, Underfoot),
// painted on a quad a hair over the paving: INSTANCE_CUSTOM is the kind
// (GroundBits.Bit), a seed, and the quad's size (m).

global uniform float wet;  // rain takes the chalk with it
uniform vec3 leaf_color : source_color = vec3(0.55, 0.45, 0.2);

varying flat float v_kind;
varying flat float v_seed;
varying flat vec2 v_size;

const float PI2 = 6.28318;
const vec3 CHALKS[5] = vec3[5](
	vec3(0.98, 0.97, 0.94), vec3(0.98, 0.84, 0.42), vec3(0.97, 0.66, 0.72), vec3(0.56, 0.78, 0.94), vec3(0.66, 0.87, 0.60));
const vec3 IRON = vec3(0.45, 0.45, 0.46);
const vec3 PAPERS[5] = vec3[5](
	vec3(0.97, 0.96, 0.93), vec3(0.98, 0.89, 0.53), vec3(0.93, 0.58, 0.53), vec3(0.70, 0.85, 0.90), vec3(0.97, 0.96, 0.93));

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137) + 0.013);
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

// A color as it looks: the web renderer (`srgb`) lights it as it is.
vec3 seen(vec3 c, bool srgb) {
	return srgb ? c : pow(c, vec3(2.2));
}

float fill(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

void vertex() {
	v_kind = INSTANCE_CUSTOM.x;
	v_seed = INSTANCE_CUSTOM.y;
	v_size = INSTANCE_CUSTOM.zw;
}

void manhole(vec2 p, float px, bool srgb, out vec3 col, out float a) {
	float r = length(p);
	float ring = v_size.x * 0.5;
	a = fill(r - ring + 0.01, px);
	float rim = fill(abs(r - ring + 0.045) - 0.022, px);
	// a cast pattern: raised studs in rows, or a sunburst
	vec2 g = p / 0.052;
	g.x += mod(floor(g.y), 2.0) * 0.5;
	float studs = fill(length(fract(g) - 0.5) - 0.3, px / 0.052);
	float spokes = fill(abs(fract(atan(p.y, p.x) / PI2 * 16.0) - 0.5) - 0.26, px / max(r, 0.05) * 3.0);
	float raised = max(rim, (v_seed > 0.5 ? studs : spokes * step(0.09, r)) * fill(r - ring + 0.075, px));
	col = seen(IRON, srgb) * mix(0.65, 1.9, raised) * (0.9 + 0.2 * noise(p * 9.0));
}

void drain(vec2 p, float px, bool srgb, out vec3 col, out float a) {
	vec2 h = v_size * 0.5 - 0.01;
	vec2 d = abs(p) - h;
	a = fill(max(d.x, d.y), px);
	float slot = fill(abs(fract(p.x / 0.05) - 0.5) - 0.25, px / 0.05) * fill(abs(abs(p.y) - h.y * 0.46) - h.y * 0.34, px);
	float frame = fill(-max(d.x, d.y) - 0.025, px);
	col = mix(seen(IRON, srgb) * 1.6, seen(vec3(0.17, 0.17, 0.17), srgb), slot * (1.0 - frame));
}

// One fallen leaf: a pointed oval with a rib down it.
void leaf(vec2 p, vec2 id, float px, bool srgb, inout vec3 col, inout float a) {
	float turn = hash(id + 3.1) * PI2;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float size = mix(0.05, 0.088, hash(id + 7.7));
	float wide = size * 0.55 * sqrt(max(0.0, 1.0 - abs(p.x) / size)) * (1.0 + 0.25 * sin(p.x * 160.0));
	float in_leaf = fill(abs(p.y) - wide, px) * step(abs(p.x), size);
	float tone = hash(id + 11.3);
	vec3 c = mix(leaf_color, tone < 0.4 ? seen(vec3(0.67, 0.50, 0.28), srgb) : seen(vec3(0.80, 0.67, 0.35), srgb), 0.25 + 0.6 * hash(id + 5.0));
	c *= 0.85 + 0.35 * step(0.0, p.y) - 0.3 * fill(abs(p.y) - 0.0015, px);
	col = mix(col, c, in_leaf);
	a = max(a, in_leaf);
}

// m from the line a to b.
float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

float box_line(vec2 p, vec2 at, vec2 half_size) {
	vec2 d = abs(p - at) - half_size;
	return abs(length(max(d, 0.0)) + min(max(d.x, d.y), 0.0));
}

// A child's drawing in chalk, 2 across: how far `p` is from a line of it (x) and
// from a line of its second color (y).
vec2 drawn(int what, vec2 p) {
	float a = 1e3;
	float b = 1e3;
	if (what == 0) {
		// a sun that smiles
		a = abs(length(p) - 0.42);
		float turn = atan(p.y, p.x) / PI2 * 10.0;
		float off = (fract(turn) - 0.5) / 10.0 * PI2;
		vec2 q = length(p) * vec2(cos(off), sin(off));
		a = min(a, stroke(q, vec2(0.55, 0.0), vec2(0.8 + 0.1 * mod(floor(turn), 2.0), 0.0)));
		b = min(length(p - vec2(-0.14, -0.1)), length(p - vec2(0.14, -0.1)));
		b = min(b, abs(length(p) - 0.24) + 10.0 * max(0.0, 0.08 - p.y));
	} else if (what == 1) {
		// a dog, to somebody
		a = abs(length(p * vec2(0.62, 1.15)) - 0.32);
		a = min(a, abs(length(p - vec2(0.6, -0.36)) - 0.21));
		for (int k = 0; k < 4; k++) {
			float x = -0.36 + 0.24 * float(k);
			a = min(a, stroke(p, vec2(x, 0.25), vec2(x - 0.02, 0.62)));
		}
		a = min(a, stroke(p, vec2(-0.5, -0.05), vec2(-0.8, -0.42)));
		b = min(stroke(p, vec2(0.5, -0.55), vec2(0.38, -0.25)), length(p - vec2(0.67, -0.4)));
		b = min(b, stroke(p, vec2(0.44, -0.2), vec2(0.66, -0.13)));
	} else if (what == 2) {
		// home, with smoke
		a = box_line(p, vec2(0.0, 0.25), vec2(0.42, 0.36));
		a = min(a, min(stroke(p, vec2(-0.55, -0.1), vec2(0.0, -0.6)), stroke(p, vec2(0.0, -0.6), vec2(0.55, -0.1))));
		b = min(box_line(p, vec2(0.14, 0.4), vec2(0.11, 0.21)), box_line(p, vec2(-0.2, 0.16), vec2(0.1, 0.1)));
		b = min(b, abs(length(p - vec2(0.46, -0.6)) - 0.08));
		b = min(b, abs(length(p - vec2(0.62, -0.78)) - 0.11));
	} else if (what == 3) {
		// a heart
		vec2 q = vec2(abs(p.x), 0.3 - p.y);
		float y = q.y - 0.75 * sqrt(max(0.0, q.x * (1.4 - q.x))) + 0.25;
		a = abs(length(vec2(q.x, y)) - 0.62) * 0.8;
		b = abs(length(vec2(q.x, y)) - 0.42) * 0.8;
	} else {
		// a flower
		float turn = atan(p.y, p.x);
		a = abs(length(p + vec2(0.0, 0.3)) - 0.3 - 0.1 * cos(atan(p.y + 0.3, p.x) * 6.0)) * 0.8;
		b = min(abs(length(p + vec2(0.0, 0.3)) - 0.1), stroke(p, vec2(0.0, 0.1), vec2(0.04, 0.85)));
		b = min(b, stroke(p, vec2(0.03, 0.6), vec2(0.3, 0.38)));
	}
	return vec2(a, b);
}

// Squares to hop: one, one, two, one, two, one. `p` is in squares.
float hopscotch(vec2 p) {
	float row = floor(p.y);
	if (row < 0.0 || row > 5.0) {
		return min(abs(p.y), abs(p.y - 6.0)) + 10.0 * max(0.0, abs(p.x) - 0.5);
	}
	bool two = row == 2.0 || row == 4.0;
	float d = two ? min(abs(p.x), abs(abs(p.x) - 1.0)) : abs(abs(p.x) - 0.5);
	float line = abs(fract(p.y + 0.5) - 0.5);
	float r = floor(p.y + 0.5);  // the line at its foot, as wide as the wider side
	float wide = (r >= 2.0 && r <= 5.0) ? 1.0 : 0.5;
	return min(d, line + 10.0 * max(0.0, abs(p.x) - wide));
}

void chalk(vec2 p, float px, bool srgb, out vec3 col, out float a) {
	int what = int(v_seed * 5.99);
	float hue = hash(vec2(floor(v_seed * 977.0), 4.0));
	vec3 one = CHALKS[int(hue * 3.99)];
	vec3 two = CHALKS[int(fract(hue * 7.3) * 1.99) + 3];
	vec2 d;
	if (what == 5) {
		float side = v_size.y / 6.3;
		d = vec2(hopscotch(vec2(p.x, p.y + v_size.y * 0.476) / side) * side, 1e3);
	} else {
		float unit = v_size.x * 0.5;
		// nobody draws a straight line
		vec2 shaky = (vec2(noise(p * 5.0), noise(p * 5.0 + 9.0)) - 0.5) * 0.05;
		d = drawn(what, p / unit + shaky) * unit;
	}
	const float HALF = 0.022;
	float first = fill(d.x - HALF, px);
	float second = fill(d.y - HALF, px);
	col = seen(mix(one, two, step(first, second)), srgb);
	float rubbed = 0.35 + 0.65 * smoothstep(0.25, 0.6, noise(p * 46.0));
	a = max(first, second) * rubbed * (0.6 + 0.3 * noise(p * 1.7 + v_seed * 9.0)) * (1.0 - 0.85 * wet);
}

void fragment() {
	vec2 p = (UV - 0.5) * v_size;
	float px = max(fwidth(p.x) + fwidth(p.y), 0.0005) * 0.6;
	vec3 col = vec3(0.0);
	float a = 0.0;
	bool srgb = OUTPUT_IS_SRGB;
	int kind = int(v_kind + 0.5);
	float rough = 0.9;
	if (kind == 0) {
		manhole(p, px, srgb, col, a);
		rough = 0.55;
	} else if (kind == 1) {
		drain(p, px, srgb, col, a);
		rough = 0.6;
	} else if (kind == 2) {
		// a drift of leaves, thinner toward its edge
		vec2 cell = floor(p / 0.17);
		for (int k = 0; k < 4; k++) {
			vec2 id = cell + vec2(float(k & 1), float(k >> 1)) - 0.5 * step(fract(p / 0.17), vec2(0.5)) * 2.0;
			vec2 at = (id + 0.25 + 0.5 * vec2(hash(id + v_seed * 91.0), hash(id.yx + v_seed * 57.0))) * 0.17;
			float keep = 1.0 - length(at) / (v_size.x * 0.5);
			if (hash(id + v_seed * 31.0) < keep * 1.5) {
				leaf(p - at, id + v_seed * 13.0, px, srgb, col, a);
			}
		}
	} else if (kind == 3) {
		// something spilled, long dry
		float r = length(p) / (v_size.x * 0.5);
		float edge = r + 0.55 * (noise(p * 3.4 + v_seed * 40.0) - 0.5) + 0.2 * (noise(p * 11.0) - 0.5);
		a = smoothstep(0.75, 0.55, edge) * mix(0.14, 0.32, v_seed) * (0.75 + 0.5 * smoothstep(0.4, 0.7, edge));
		col = seen(vec3(0.30, 0.28, 0.26), srgb);
	} else if (kind == 4) {
		// chewing gum, trodden flat
		vec2 cell = floor(p / 0.21);
		vec2 at = (cell + 0.25 + 0.5 * vec2(hash(cell + v_seed * 17.0), hash(cell.yx + v_seed * 71.0))) * 0.21;
		float keep = 1.0 - length(at) / (v_size.x * 0.5);
		float r = 0.011 + 0.013 * hash(cell + 9.0);
		a = fill(length(p - at) - r, px) * step(hash(cell + v_seed * 5.0), keep * 0.8) * 0.5;
		col = hash(cell + 2.0) < 0.6 ? seen(vec3(0.35), srgb) : seen(vec3(0.86, 0.84, 0.82), srgb);
	} else if (kind == 6) {
		// small stones and twigs, a shade off the sand
		vec2 cell = floor(p / 0.14);
		vec2 at = (cell + 0.25 + 0.5 * vec2(hash(cell + v_seed * 23.0), hash(cell.yx + v_seed * 67.0))) * 0.14;
		float keep = 1.0 - length(at) / (v_size.x * 0.5);
		float turn = hash(cell + 4.0) * PI2;
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (p - at);
		bool twig = hash(cell + 6.0) < 0.12;
		float r = 0.010 + 0.020 * hash(cell + 9.0) * hash(cell + 1.0);
		float d = twig ? max(abs(q.x) - 0.055, abs(q.y) - 0.004) : length(q * vec2(1.0, 1.35)) - r;
		a = fill(d, px) * step(hash(cell + v_seed * 5.0), keep * 1.3);
		vec3 stone = mix(vec3(0.55, 0.50, 0.43), vec3(0.86, 0.82, 0.74), hash(cell + 2.0));
		col = seen(twig ? vec3(0.42, 0.32, 0.22) : stone, srgb) * (q.y < 0.0 ? 1.1 : 0.75);
	} else if (kind == 7) {
		// somebody walked here, and one of them on four feet
		float along = p.y + 0.5 * v_size.y;
		float side = step(0.5, fract(along / 0.62)) * 2.0 - 1.0;
		vec2 q = vec2(p.x + 0.13 - side * 0.085, (fract(along / 0.31) - 0.5) * 0.31);
		float sole = min(length(q * vec2(1.0, 0.52) - vec2(0.0, 0.02)) - 0.04, length(q + vec2(0.0, 0.075)) - 0.03);
		float pside = step(0.5, fract(along / 0.36)) * 2.0 - 1.0;
		vec2 paw = vec2(p.x - 0.17 - pside * 0.045, (fract(along / 0.18) - 0.5) * 0.18);
		float pads = length(paw) - 0.017;
		for (int k = -1; k <= 1; k++) {
			pads = min(pads, length(paw - vec2(float(k) * 0.018, 0.027 - 0.004 * abs(float(k)))) - 0.008);
		}
		a = max(fill(sole, px * 2.0), fill(pads, px * 1.5)) * 0.24 * smoothstep(0.5, 0.35, abs(p.y) / v_size.y);
		col = seen(vec3(0.38, 0.29, 0.18), srgb);
	} else if (kind == 8) {
		vec2 cell = floor(p / 0.12);
		vec2 at = (cell + 0.3 + 0.4 * vec2(hash(cell + v_seed * 19.0), hash(cell.yx + v_seed * 53.0))) * 0.12;
		float keep = 1.0 - length(at) / (v_size.x * 0.5);
		vec2 q = p - at;
		float petals = 0.021 + 0.005 * cos(atan(q.y, q.x) * 9.0);
		a = fill(length(q) - petals, px) * step(hash(cell + v_seed * 5.0), keep * 0.9);
		bool yolk = hash(cell + 3.0) < 0.2;  // a dandelion
		col = seen(yolk ? vec3(0.96, 0.80, 0.20) : mix(vec3(0.97, 0.96, 0.93), vec3(0.95, 0.76, 0.20), fill(length(q) - 0.008, px)), srgb);
	} else if (kind == 9) {
		chalk(p, px, srgb, col, a);
	} else {
		// a flyer, a ticket, a napkin
		vec2 d = abs(p) - v_size * 0.5 + 0.012 + 0.006 * noise(p * 40.0);
		a = fill(max(d.x, d.y), px);
		col = seen(PAPERS[int(v_seed * 4.99)], srgb);
		vec2 q = p / v_size + 0.5;
		float ink = step(0.18, q.x) * step(q.x, 0.82) * step(0.5, fract(q.y * 7.0)) * step(0.35, q.y) * step(q.y, 0.9);
		col *= 1.0 - 0.45 * ink - 0.5 * step(0.12, q.y) * step(q.y, 0.27) * step(0.12, q.x) * step(q.x, 0.88);
		col *= 0.93 + 0.12 * step(0.02, p.x + p.y * 0.3);  // folded once
	}
	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
