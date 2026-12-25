shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
// Whoever shows a trick (docs/specs/first-walk.md): one warm color, thin
// where one looks straight at it and bright along the edges, so it is plain
// that nobody is there.

uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.2);
uniform float share : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = mix(tint, vec3(1.0, 0.96, 0.82), rim * 0.6);
	ALPHA = share * mix(0.42, 0.95, rim);
}
