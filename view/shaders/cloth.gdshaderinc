// What people wear and the hair on their heads, seen close: how cloth is woven, how hair
// lies in locks, and how both catch the light (docs/specs/people.md, How they look).
// Included by crowd_body.gdshader and human_wear.gdshader.

// What cloth is: a T-shirt's jersey, ribbed knit, linen, denim, cotton twill.
const int JERSEY = 0, KNIT = 1, LINEN = 2, DENIM = 3, TWILL = 4;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9137.3);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The normal of a surface raised by `h` (m), by how that changes from pixel to pixel;
// `at` is the point in view space.
vec3 raised(vec3 n, vec3 at, float h) {
	vec3 dx = dFdx(at);
	vec3 dy = dFdy(at);
	vec3 a = cross(dy, n);
	vec3 b = cross(n, dx);
	float det = dot(dx, a);
	vec3 slope = sign(det) * (dFdx(h) * a + dFdy(h) * b);
	vec3 out_ = abs(det) * n - slope;
	return dot(out_, out_) > 1e-24 ? normalize(out_) : n;
}

// How a cloth is woven at `q` (m along it and up): lighter and darker, 0 in the mean.
float weave(vec2 q, int cloth, float px) {
	if (cloth == KNIT) {
		float near = 1.0 - smoothstep(0.0012, 0.004, px);
		float row = q.y * 520.0 + 1.6 * abs(fract(q.x * 62.0) - 0.5) * 2.0;
		return near * (0.10 * sin(row) + 0.13 * (abs(fract(q.x * 62.0) - 0.5) * 4.0 - 1.0));
	} else if (cloth == LINEN) {
		float near = 1.0 - smoothstep(0.001, 0.005, px);
		return near * (0.11 * (soft(q * vec2(60.0, 700.0)) + soft(q * vec2(700.0, 60.0)) - 1.0));
	} else if (cloth == DENIM) {
		float near = 1.0 - smoothstep(0.0012, 0.005, px);
		return near * (0.13 * sin((q.x + q.y) * 900.0) + 0.16 * (soft(q * vec2(420.0, 46.0)) - 0.5)) + 0.12 * (soft(q * 24.0) - 0.5);
	} else if (cloth == TWILL) {
		return (1.0 - smoothstep(0.0012, 0.004, px)) * 0.06 * sin((q.x - q.y) * 700.0);
	}
	return 0.04 * (soft(q * 90.0) - 0.5);
}

// Hair in locks: how light each is, and how it is raised.
// `q` is the point from the middle of the head.
vec3 locks(vec3 col, vec3 q, float px, float salt, inout float h) {
	float round_it = atan(q.x, -q.z);
	float near = 1.0 - smoothstep(0.004, 0.014, px);
	float wave = round_it * 9.0 + 0.9 * sin(q.y * 21.0 + salt * 9.0) + q.y * 3.0;
	float lock_ = soft(vec2(wave * 1.3, q.y * 5.0));
	float strand = soft(vec2(wave * 7.0, q.y * 9.0));
	h += near * (0.0045 * lock_ + 0.0022 * strand);
	col *= 1.0 + near * (0.42 * (lock_ - 0.5) + 0.34 * (strand - 0.5));
	// the ring of light round a head of hair
	float ring = q.y - 0.105 - 0.022 * strand - 0.012 * sin(round_it * 5.0);
	float shine = exp(-pow(ring / 0.02, 2.0)) * (0.35 + 0.65 * strand);
	return col + (col * 1.5 + vec3(0.035)) * shine * 0.5 * near;
}
