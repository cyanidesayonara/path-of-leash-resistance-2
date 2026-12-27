shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Soap film: clear in the middle, all colors at its edge, a window's light on it.

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 film = 0.72 + 0.28 * cos(6.28318 * (rim * 1.3 + NORMAL.y * 0.35 + vec3(0.0, 0.33, 0.67)));
	float glint = smoothstep(0.975, 0.99, dot(NORMAL, normalize(vec3(-0.45, 0.65, 0.6))));
	ALBEDO = mix(film, vec3(1.0), glint);
	ALPHA = clamp(0.1 + 0.65 * pow(max(rim, 0.0), 2.2) + glint, 0.0, 0.95);
}
