shader_type spatial;
render_mode cull_disabled;
// Washing on a balcony line (docs/specs/barri-style.md): pinned along its top
// edge, the hem swinging in the breeze, each piece out of step with the next.
// The colour comes from the MultiMesh instance.

uniform float sway = 0.07; // m at the hem
uniform float speed = 1.6;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = dot(origin.xz, vec2(1.7, 2.3));
	float hang = clamp(0.25 - VERTEX.y, 0.0, 0.5) * 2.0;
	VERTEX.z += sin(TIME * speed + phase) * sway * hang;
	VERTEX.x += sin(TIME * speed * 0.7 + phase * 1.3) * sway * 0.3 * hang;
}

void fragment() {
	float fold = 0.9 + 0.1 * sin(UV.x * 18.0);
	ALBEDO = COLOR.rgb * fold;
	ROUGHNESS = 0.95;
	BACKLIGHT = COLOR.rgb * 0.35;
}
