shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The light a lamp throws at night, painted: a pool on the pavement (UV from
// its middle), a halo that turns to the camera, or the haze in its cone
// (docs/specs/night.md). INSTANCE_CUSTOM.x is a lamp's own flicker seed.

uniform int kind = 0;  // 0 pool, 1 halo, 2 cone
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.40);
uniform float strength = 0.0;

varying flat float v_seed;

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
	if (kind == 1) {
		vec3 at = MODEL_MATRIX[3].xyz;
		float size = length(MODEL_MATRIX[0].xyz);
		vec3 view_at = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(view_at + vec3(VERTEX.xy * size, 0.12), 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);  // once written, always
	}
}

void fragment() {
	float steady = 0.94 + 0.06 * sin(TIME * 2.3 + v_seed * 40.0);
	if (v_seed > 0.94) {
		steady *= step(0.12, fract(sin(floor(TIME * 9.0) + v_seed) * 43.7));  // the one that wants a new bulb
	}
	float r = length(UV - 0.5) * 2.0;
	float light;
	if (kind == 0) {
		float fall = clamp(1.0 - r, 0.0, 1.0);
		light = fall * fall * (3.0 - 2.0 * fall) * 0.62;
	} else if (kind == 1) {
		float fall = clamp(1.0 - r, 0.0, 1.0);
		light = pow(fall, 3.0) * 0.55 + pow(fall, 14.0) * 1.2;
	} else {
		float edge = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 1.6);
		light = edge * (1.0 - UV.y) * (1.0 - UV.y) * 0.11;
	}
	ALBEDO = tint * light * steady * strength;
}
