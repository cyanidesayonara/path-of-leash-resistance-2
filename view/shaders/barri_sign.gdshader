shader_type spatial;
// A barri's name in raised letters (docs/specs/skyline.md, The name), each in
// what the barri is made of. `pattern` counts BarriAround.PATTERNS; the
// drawing is laid over the letter's front in cap heights, and runs round its
// sides, which are darker.
uniform int pattern = 0;
uniform vec3 a : source_color = vec3(0.8, 0.3, 0.2);
uniform vec3 b : source_color = vec3(0.95, 0.8, 0.3);
uniform vec3 c : source_color = vec3(1.0, 0.95, 0.85);
uniform float cap = 10.0;  // m, a capital's height
uniform float night = 0.0;

varying vec3 v_at;
varying vec3 v_n;

vec2 hash22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float line_at(float d, float w) {
	float s = max(fwidth(d), 1e-4);
	return 1.0 - smoothstep(w - s, w + s, abs(d));
}

// x, y: which shard; z: how near its edge.
vec3 shard(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 id = g;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 h = hash22(g + o);
			float d = length(o + h - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = g + o;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(id, d2 - d1);
}

vec3 pick(float h) {
	return h < 0.45 ? a : (h < 0.75 ? b : c);
}

vec3 laid(vec2 p, vec2 size, float shift, float joint, vec3 grout) {
	float row = floor(p.y / size.y);
	vec2 q = vec2(p.x / size.x + shift * mod(row, 2.0), p.y / size.y);
	vec2 cell = floor(q);
	vec2 f = abs(fract(q) - 0.5) * size;
	float h = hash22(cell).x;
	float edge = step(size.x * 0.5 - joint, f.x) + step(size.y * 0.5 - joint, f.y);
	return mix(mix(a, b, h), grout, clamp(edge, 0.0, 1.0));
}

vec3 paint(vec2 p) {
	if (pattern == 0) { // stripes on the slant, a festa's paper
		float t = fract((p.x + p.y) * 2.2);
		return t < 0.72 ? a : (t < 0.86 ? b : c);
	}
	if (pattern == 1) { // trencadis
		vec3 s = shard(p * 5.5);
		return mix(vec3(0.95, 0.92, 0.85), pick(hash22(s.xy).y * 0.9), smoothstep(0.02, 0.07, s.z));
	}
	if (pattern == 2) { // fairground bulbs
		vec2 q = fract(p * 5.0) - 0.5;
		return mix(a, b, 1.0 - smoothstep(0.2, 0.26, length(q)));
	}
	if (pattern == 3) { // planks
		float row = floor(p.y * 5.0);
		vec3 wood = mix(a, c, hash22(vec2(row, 3.0)).x);
		wood *= 0.92 + 0.08 * sin(p.x * 9.0 + row * 2.0 + sin(p.y * 60.0));
		return mix(wood, b * 0.6, line_at(fract(p.y * 5.0) - 0.5 - 0.46, 0.04));
	}
	if (pattern == 4) { // stained glass
		vec3 s = shard(p * 4.0);
		return mix(vec3(0.2, 0.17, 0.16), pick(hash22(s.xy).y), smoothstep(0.06, 0.1, s.z));
	}
	if (pattern == 5) { // the Eixample's paving tile: a flower in a square
		vec2 q = fract(p * 3.4) - 0.5;
		float r = length(q);
		float petals = 0.2 + 0.09 * cos(atan(q.y, q.x) * 4.0);
		vec3 tile = mix(a, c, line_at(r - petals, 0.03) + line_at(r - 0.07, 0.025));
		return mix(tile, c, step(0.47, max(abs(q.x), abs(q.y))));
	}
	if (pattern == 6) { // squared stone
		return laid(p, vec2(0.46, 0.26), 0.5, 0.012, b * 0.62);
	}
	if (pattern == 7) { // a mural: a sunset over a hill
		vec3 wall = mix(a, c, smoothstep(0.1, 0.95, p.y));
		return mix(wall, b, smoothstep(-0.02, 0.02, sin(p.x * 3.4 + 0.6) * 0.1 + 0.24 - p.y));
	}
	if (pattern == 8) { // a clipped hedge, in flower
		float n = hash22(floor(p * 26.0)).x;
		vec3 leaves = mix(a, b, n);
		return mix(leaves, c, step(0.965, hash22(floor(p * 17.0) + 5.0).y));
	}
	if (pattern == 9) { // a sailor's shirt
		return fract(p.y * 4.0 + 0.1) < 0.36 ? a : b;
	}
	if (pattern == 10) { // cut glass, as an anis bottle
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 4.0;
		vec2 f = fract(q);
		vec3 facet = mix(a, b, f.x * 0.5 + f.y * 0.5);
		return mix(facet, c, step(0.94, hash22(floor(q)).x) * 0.8);
	}
	if (pattern == 11) { // domino spots
		vec2 q = fract(p * 3.6) - 0.5;
		return mix(a, b, 1.0 - smoothstep(0.17, 0.21, length(q)));
	}
	if (pattern == 12) { // board-marked concrete, a band of the plant's red
		float row = floor(p.y * 7.0);
		vec3 wall = mix(a, b, hash22(vec2(row, 1.0)).x);
		return mix(wall, c, step(0.76, p.y) * step(p.y, 0.9));
	}
	if (pattern == 13) { // brick
		return laid(p, vec2(0.24, 0.1), 0.5, 0.008, c);
	}
	if (pattern == 14) { // limewash with a blue foot
		return mix(a * (0.97 + 0.03 * hash22(floor(p * 12.0)).x), b, step(p.y, 0.2));
	}
	// tesserae
	vec2 q = p * 12.0;
	vec2 f = abs(fract(q) - 0.5);
	vec3 stone = pick(hash22(floor(q)).x) * (0.9 + 0.2 * hash22(floor(q) + 9.0).y);
	return mix(stone, b * 0.75, step(0.43, max(f.x, f.y)));
}

void vertex() {
	v_at = VERTEX / cap;
	v_n = NORMAL;
}

void fragment() {
	vec2 p = abs(v_n.z) > 0.5 ? v_at.xy : (abs(v_n.x) > 0.6 ? vec2(v_at.z, v_at.y) : vec2(v_at.x, v_at.z));
	vec3 col = paint(p);
	if (abs(v_n.z) < 0.5) {
		col *= 0.55;
	}
	ALBEDO = col;
	ROUGHNESS = 0.7;
	float glow = pattern == 2 ? distance(col, a) * 1.6 : 0.4;
	EMISSION = col * night * glow;
}
