shader_type spatial;
// Laid brick on a sculpted wall (StationHouse, BadalonaTown), courses by the
// world's own metres so they meet round a corner. Plain color from afar.

uniform vec3 brick : source_color = vec3(0.45, 0.18, 0.14);
uniform vec3 mortar : source_color = vec3(0.66, 0.60, 0.52);
const vec2 SIZE = vec2(0.30, 0.095);

varying vec3 v_pos;
varying vec3 v_nor;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 at = vec2(abs(v_nor.x) > 0.6 ? v_pos.z : v_pos.x, v_pos.y);
	float px = fwidth(at.x) + fwidth(at.y);
	vec2 b = at / SIZE;
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 f = fract(b);
	float near = clamp(1.4 - px / SIZE.y * 2.2, 0.0, 1.0);
	float joint = clamp(step(f.x, 0.05) + step(f.y, 0.15), 0.0, 1.0);
	float shade = mix(0.5, hash21(floor(b)), near);
	vec3 col = brick * (0.82 + 0.34 * shade);
	ALBEDO = mix(col, mortar, mix(0.14, joint * 0.7, near));
	ROUGHNESS = 0.92;
}
