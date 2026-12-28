shader_type spatial;
// A football: twelve dark patches on cream, the corners of an icosahedron.

const float G = 1.618034;
uniform vec3 skin : source_color = vec3(0.95, 0.91, 0.82);
uniform vec3 patch_color : source_color = vec3(0.14, 0.16, 0.28);
varying vec3 v_at;

void vertex() {
	v_at = normalize(VERTEX);
}

void fragment() {
	vec3 a = abs(normalize(v_at));
	float near = max(dot(a, vec3(0.0, 1.0, G)), max(dot(a, vec3(1.0, G, 0.0)), dot(a, vec3(G, 0.0, 1.0))));
	near /= sqrt(1.0 + G * G);
	float px = fwidth(near) + 0.002;
	ALBEDO = mix(skin, patch_color, smoothstep(0.93 - px, 0.93 + px, near));
	ROUGHNESS = 0.55;
}
