shader_type spatial;
// A painted wall (docs/specs/sant-adria.md): big flat shapes in five colors
// over whitewash, laid by the metre, no picture to download. `done` is how
// much of it is painted yet, from its left end; the rest is only sketched.

uniform float seed = 1.0;
uniform float done : hint_range(0.0, 1.0) = 1.0;
uniform float scale = 1.0;
uniform float from_x = 0.0; // m, its left end
uniform float wide = 12.0; // m
uniform vec3 base_color : source_color = vec3(0.86, 0.84, 0.78);
uniform vec3 color_a : source_color = vec3(0.93, 0.62, 0.16);
uniform vec3 color_b : source_color = vec3(0.10, 0.60, 0.60);
uniform vec3 color_c : source_color = vec3(0.82, 0.24, 0.42);
uniform vec3 color_d : source_color = vec3(0.23, 0.42, 0.76);
uniform vec3 ink : source_color = vec3(0.13, 0.13, 0.17);

varying vec3 v_at;
varying vec3 v_normal;

float hash11(float p) {
	p = fract((p + seed * 7.13) * 0.1031);
	p *= p + 33.33;
	return fract(p * (p + p));
}

vec3 pick(float h) {
	if (h < 0.26) {
		return color_a;
	}
	if (h < 0.52) {
		return color_b;
	}
	return h < 0.76 ? color_c : color_d;
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	bool side = abs(v_normal.x) > abs(v_normal.z);
	vec2 p = (side ? v_at.zy : v_at.xy) / scale;
	float soft = max(fwidth(p.x), fwidth(p.y)) + 0.004;
	vec3 col = base_color;
	float line = 0.0;
	// a hill of color behind, two waves deep
	float hill = 1.5 + 0.55 * sin(p.x * 0.55 + seed) + 0.3 * sin(p.x * 1.3 + seed * 2.0);
	col = mix(col, pick(hash11(floor(p.x / 5.0) + 3.0)), 1.0 - smoothstep(-soft, soft, p.y - hill));
	line = max(line, 1.0 - smoothstep(0.03, 0.03 + soft, abs(p.y - hill)));
	// rings and half suns, one every 2.6 m
	for (float k = -1.0; k <= 1.0; k += 1.0) {
		float cell = floor(p.x / 2.6) + k;
		float h = hash11(cell);
		vec2 at = vec2((cell + 0.5 + (h - 0.5) * 0.5) * 2.6, 0.9 + 1.5 * hash11(cell + 40.0));
		float r = 0.55 + 0.75 * hash11(cell + 80.0);
		float d = length(p - at);
		float disc = 1.0 - smoothstep(-soft, soft, d - r);
		float ring = fract(d / r * (h > 0.5 ? 3.0 : 1.0));
		vec3 shape = mix(pick(hash11(cell + 11.0)), pick(hash11(cell + 21.0)), step(0.5, ring));
		// some are split like an orange
		float spoke = step(0.5, fract(atan(p.y - at.y, p.x - at.x) / 6.2832 * 6.0));
		shape = mix(shape, base_color, h < 0.3 ? spoke * 0.9 : 0.0);
		col = mix(col, shape, disc);
		line = max(line, 1.0 - smoothstep(0.035, 0.035 + soft, abs(d - r)));
	}
	col = mix(col, ink, line * 0.9);
	// not reached yet: bare wall with the drawing on it
	float left = clamp((v_at.x - from_x) / wide, 0.0, 1.0);
	vec3 sketch = mix(base_color, base_color * 0.62, line * 0.8);
	col = mix(sketch, col, done >= 1.0 ? 1.0 : 1.0 - smoothstep(done - 0.02, done, left));
	col *= mix(0.8, 1.0, smoothstep(0.0, 0.7, v_at.y));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
