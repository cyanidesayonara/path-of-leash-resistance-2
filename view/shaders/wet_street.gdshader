shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// The street La Neteja has wetted (docs/specs/chases.md): a dark sheen that
// runs ahead of the brushes to a ragged lip, suds near them, and behind them
// a clean stripe that dries. UV.x is meters along the way, UV.y -1 to 1
// across it. Drawn by view/sweeper_view.gd.

uniform vec3 water_color : source_color = vec3(0.28, 0.41, 0.54);
uniform vec3 foam_color : source_color = vec3(0.93, 0.97, 0.98);
uniform float nose = -20.0; // m along: the brushes
uniform float reach = 0.0; // m of water ahead of them
uniform float dries = 24.0; // m behind them until the stone is dry
uniform float swept = 0.4; // share of the width the brushes cover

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
	float ragged = 2.2 * (noise(w * 0.7) - 0.5) + 0.8 * (noise(w * 2.3) - 0.5);
	float ahead = UV.x - nose;
	float side = 1.0 - smoothstep(0.78, 0.98, abs(UV.y) + 0.16 * (noise(w * 1.1) - 0.5));
	float front = 1.0 - smoothstep(reach - 0.25, reach, ahead + ragged);
	float behind = smoothstep(-dries, -2.0, ahead + ragged);
	float wet = side * front * behind;
	// puddles stand where the stone dips
	float pool = smoothstep(0.42, 0.62, noise(w * 0.55 + 7.0)) * step(0.0, ahead);
	float lip = smoothstep(reach - 0.7, reach - 0.15, ahead + ragged) * front * side;
	float lace = smoothstep(0.55, 0.72, noise(w * 2.6 + vec2(TIME * 0.35, 0.0)));
	lace *= smoothstep(0.4, 0.62, noise(w * 6.5 - vec2(0.0, TIME * 0.5)));
	float suds = lace * (1.0 - smoothstep(0.5, 8.0, ahead)) * step(-1.0, ahead);
	suds *= 1.0 - smoothstep(0.5, 0.95, abs(UV.y));
	float foam = clamp((lip * 0.8 + suds) * wet, 0.0, 1.0);
	float ripple = noise(w * 5.0 + TIME * 1.4) - noise(w * 5.0 + vec2(0.3, 0.0) + TIME * 1.4);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(ripple, 0.0, ripple, 0.0)).xyz * 0.25 * pool);
	ALBEDO = mix(water_color, foam_color, foam);
	ALPHA = clamp(wet * mix(0.4, 0.66, pool) * mix(0.7, 1.0, step(0.0, ahead)) + foam * 0.7, 0.0, 0.95);
	ROUGHNESS = mix(mix(0.22, 0.04, pool), 0.8, foam);
	SPECULAR = 0.7;
}
