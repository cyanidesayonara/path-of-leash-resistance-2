shader_type spatial;
// A tongue of fire (DimoniFire): a card that always stands up and turns to the
// camera, its edge eaten by noise that climbs. INSTANCE_CUSTOM.x tells them apart.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 deep : source_color = vec3(0.86, 0.16, 0.03);
uniform vec3 flame : source_color = vec3(1.0, 0.48, 0.08);
uniform vec3 core : source_color = vec3(1.0, 0.86, 0.42);

varying float v_seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x);
	float high = mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x);
	return mix(low, high, f.y);
}

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(1e-5, 0.0, 0.0));
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) + 0.25 * normalize(-to) * vec3(1.0, 0.0, 1.0));
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 world = at + side * VERTEX.x * size.x + up * VERTEX.y * size.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world;
}

void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME * 1.7 + v_seed * 17.0;
	float n = noise(vec2(UV.x * 3.0 + v_seed * 31.0, up * 2.6 - t * 1.5));
	n = 0.65 * n + 0.35 * noise(vec2(UV.x * 7.0 - v_seed * 13.0, up * 6.0 - t * 3.0));
	float lean = (noise(vec2(v_seed * 9.0, up * 1.6 - t)) - 0.5) * 0.5 * up;
	float wide = mix(0.44, 0.03, pow(clamp(up, 0.0, 1.0), 0.85));
	float body = 1.0 - abs(UV.x - 0.5 - lean) / wide;
	float heat = clamp(body * 1.25 - n * up * 1.7 - max(0.0, 0.1 - up) * 6.0, 0.0, 1.0);
	vec3 col = mix(deep, flame, smoothstep(0.0, 0.42, heat));
	col = mix(col, core, smoothstep(0.42, 0.95, heat));
	ALBEDO = col * smoothstep(0.0, 0.3, heat) * strength * 0.62;
}
