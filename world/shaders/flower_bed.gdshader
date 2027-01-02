shader_type spatial;
// A planted bed seen from a dog's height and from over the roofs
// (docs/specs/park-guell.md): leaves of three greens, and over them flowers
// with petals and an eye, in drifts of one color. With no flowers it is a
// clipped hedge. Laid on the world, so beds side by side differ; far off it all
// fades to its own average.

uniform vec3 blooms[4] : source_color;
uniform vec3 eye : source_color = vec3(0.95, 0.78, 0.25);
uniform vec3 leaf : source_color = vec3(0.30, 0.44, 0.19);
uniform float leaf_size = 0.055; // m
uniform float every = 0.17; // m from flower to flower
uniform float petals = 5.0;
uniform float drift = 1.1; // m, how far one color holds
uniform float full : hint_range(0.0, 1.0) = 0.8; // share of the places with a flower

varying vec3 v_at;
varying vec3 v_normal;

vec2 hash22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 bloom_of(vec2 spot) {
	vec2 bent = spot + 0.4 * drift * vec2(sin(spot.y * 2.3 / drift), sin(spot.x * 1.9 / drift));
	return blooms[int(hash22(floor(bent / drift) + 3.7).x * 3.999)];
}

// Small pointed leaves, lying every way.
vec3 leaves(vec2 at, float told) {
	vec2 p = at / leaf_size;
	p += 0.55 * vec2(sin(p.y * 0.9 + sin(p.x * 0.31)), sin(p.x * 0.8 + 1.7 * sin(p.y * 0.23)));
	p.y += 0.5 * mod(floor(p.x), 2.0); // no two rows side by side
	vec2 cell = floor(p);
	vec2 roll = hash22(cell + 17.0);
	vec2 d = fract(p) - 0.5;
	float a = roll.x * 6.283;
	d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	float blade = 1.0 - smoothstep(0.30, 0.42, length(d * vec2(0.85, 1.7)));
	vec3 col = mix(leaf * 0.55, leaf * (0.85 + 0.5 * roll.y), blade);
	col = mix(leaf * 0.85, col, told);
	// clumps in and out of the light, a couple of hands wide
	vec2 c = at * 2.6;
	float lit = sin(c.x + 1.7 * sin(c.y * 0.83)) * sin(c.y * 1.21 + 1.3 * sin(c.x * 0.71));
	return col * (1.0 + 0.12 * lit);
}

void fragment() {
	vec3 n = abs(v_normal);
	vec2 at = n.y > max(n.x, n.z) * 0.6 ? v_at.xz : (n.x > n.z ? v_at.zy : v_at.xy);
	float px = max(length(dFdx(at)), length(dFdy(at)));
	vec3 col = leaves(at, 1.0 - smoothstep(0.22, 0.65, px / leaf_size));
	vec2 p = at / every;
	float soft = px / every + 0.02;
	float near = 9.0;
	vec3 over = col;
	float laid = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = floor(p) + vec2(float(x), float(y));
			vec2 roll = hash22(id + 41.0);
			vec2 more = hash22(id + 5.3);
			if (more.x > full) {
				continue;
			}
			vec2 mid = id + 0.2 + 0.6 * roll;
			vec2 d = p - mid;
			float r = length(d);
			float size = 0.34 + 0.16 * more.y;
			float turn = atan(d.y, d.x + 1e-5) + roll.x * 6.283;
			float edge = size * (0.80 + 0.20 * cos(turn * petals));
			float on = 1.0 - smoothstep(edge - soft, edge + soft, r);
			if (on > 0.0 && roll.y + more.y < near) {
				near = roll.y + more.y; // the one on top
				vec3 petal = bloom_of(mid * every) * (0.82 + 0.3 * roll.y);
				petal *= 0.78 + 0.3 * smoothstep(0.0, size, r);
				over = mix(petal, eye, 1.0 - smoothstep(size * 0.28 - soft, size * 0.28 + soft, r));
				laid = on;
			}
		}
	}
	col = mix(col, over, laid);
	float told = 1.0 - smoothstep(0.35, 1.0, px / every);
	vec3 far_off = mix(leaf * 0.85, bloom_of(at), full * 0.5);
	ALBEDO = mix(far_off, col, told);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
