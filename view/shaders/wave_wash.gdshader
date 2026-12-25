shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// The wave's water over the promenade (docs/specs/sitges.md): a thin sheet
// that runs up from the wall behind a lip of foam, runs back thinner, and
// leaves the stone dark for a while. UV.y is 0 at the wall and 1 as far as
// it ever comes. Drawn by view/wave_view.gd.

uniform vec3 water_color : source_color = vec3(0.36, 0.6, 0.66);
uniform vec3 foam_color : source_color = vec3(0.95, 0.97, 0.95);
uniform float reach = 0.0; // share of the ground under water
uniform float damp = 0.0; // how wet the stone still is
uniform float wetted = 1.0; // share of the ground it has been over
uniform float churn = 0.0; // 1 while it comes, 0 while it runs back

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz;
	// its ends are ragged and its lip is no straight line
	float ends = min(UV.x, 1.0 - UV.x) * 9.0;
	float edge = 0.1 * (noise(w * 0.9) - 0.5) + 0.05 * (noise(w * 2.7) - 0.5);
	float side = smoothstep(0.0, 0.35, ends + noise(w * 1.7) * 0.5 - 0.2);
	float front = reach + edge * step(0.01, reach);
	float under = (1.0 - smoothstep(front - 0.01, front + 0.01, UV.y)) * side;
	float lip = smoothstep(front - 0.16, front - 0.01, UV.y) * under;
	float lace = smoothstep(0.52, 0.7, noise(w * 3.2 + vec2(0.0, TIME * 1.6)));
	lace *= smoothstep(0.35, 0.6, noise(w * 7.0 - vec2(TIME * 0.7, 0.0)));
	float foam = clamp(lip * 1.2 + lace * mix(0.45, 0.9, churn), 0.0, 1.0) * under;
	float wet = damp * side * step(UV.y, wetted) * (1.0 - smoothstep(0.86, 1.0, UV.y + edge * 1.5));
	vec3 col = mix(water_color * 0.42, water_color, under);
	ALBEDO = mix(col, foam_color, foam);
	ALPHA = clamp(max(under * mix(0.5, 0.96, foam), wet * 0.38), 0.0, 1.0);
	ROUGHNESS = mix(0.12, 0.85, foam);
	SPECULAR = 0.5;
}
