shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
// The haze round the barri, laid over something in full color that leaves it: as
// thick at each point as the pale city's there (pale_city.gdshader), whose
// uniforms these are.

uniform vec3 haze_color : source_color = vec3(0.91, 0.85, 0.75);
uniform vec4 inside = vec4(0.0, 0.0, 100.0, 100.0);  // the barri: x0, z0, x1, z1
uniform float reach = 230.0;  // m

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 out_by = max(max(inside.xy - v_world.xz, v_world.xz - inside.zw), vec2(0.0));
	float away = length(out_by) / reach;
	ALBEDO = haze_color;
	ALPHA = smoothstep(0.0, 0.8, away);
}
