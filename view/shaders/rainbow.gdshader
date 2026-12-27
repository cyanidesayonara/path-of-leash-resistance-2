shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The bow after a shower (docs/specs/weather.md): UV.x across it, from the
// inside out, UV.y along it. Seven soft bands, gone at its feet.

uniform float strength = 0.0;

vec3 band(float t) {
	// violet inside, red outside
	vec3 c = vec3(0.0);
	c += vec3(0.46, 0.16, 0.7) * exp(-pow((t - 0.14) / 0.12, 2.0));
	c += vec3(0.1, 0.3, 0.85) * exp(-pow((t - 0.3) / 0.12, 2.0));
	c += vec3(0.1, 0.65, 0.25) * exp(-pow((t - 0.47) / 0.13, 2.0));
	c += vec3(0.8, 0.65, 0.05) * exp(-pow((t - 0.65) / 0.12, 2.0));
	c += vec3(0.85, 0.16, 0.05) * exp(-pow((t - 0.84) / 0.12, 2.0));
	return c;
}

void fragment() {
	float feet = smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.84, UV.y);
	ALBEDO = band(UV.x) * strength * feet;
}
