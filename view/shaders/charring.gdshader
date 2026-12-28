shader_type spatial;
// Painted papier-mache as it burns (DimoniFire): black from below, glowing
// where the fire has got to, and in the end holes. `burnt` runs 0 to 1.
uniform vec3 paint : source_color = vec3(0.7, 0.2, 0.15);
uniform float rough : hint_range(0.0, 1.0) = 0.8;
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 1.0; // the embers' heat
uniform float low = -2.8; // m, its foot and its top in its own frame
uniform float high = 2.8;
const vec3 COAL = vec3(0.012, 0.010, 0.010);
const vec3 EMBER = vec3(1.0, 0.24, 0.03);

varying vec3 v_at;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	i.z += 1.0;
	vec4 b = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	a = mix(a, b, f.z);
	vec2 c = mix(a.xz, a.yw, f.x);
	return mix(c.x, c.y, f.y);
}

void vertex() {
	v_at = VERTEX;
}

void fragment() {
	float n = noise(v_at * 2.6) * 0.7 + noise(v_at * 8.0) * 0.3;
	float up = clamp((v_at.y - low) / (high - low), 0.0, 1.0);
	// how long the fire has been at this spot, in shares of the whole burn
	float since = burnt * 1.7 - up * 0.75 - n * 0.35;
	float black = smoothstep(0.0, 0.09, since);
	if (since > 0.55 + 0.75 * n) {
		discard;
	}
	float line = smoothstep(-0.05, 0.02, since) * (1.0 - smoothstep(0.03, 0.2, since));
	float veins = smoothstep(0.60, 0.72, noise(v_at * 5.0 + vec3(0.0, TIME * 0.15, 0.0))) * black;
	ALBEDO = mix(paint, COAL, black);
	ROUGHNESS = mix(rough, 0.95, black);
	EMISSION = EMBER * (line * 5.0 + veins * 2.4) * glow * step(0.001, burnt);
}
