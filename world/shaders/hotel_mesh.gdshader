shader_type spatial;
// The round hotel's skin (docs/specs/raval.md): a fine metal mesh hung round
// ten floors of glass. By day it is gray cloth with the floors behind it; at
// night each room's light shows through, and colors drift round it.

uniform float evening = 0.0;
uniform vec3 metal : source_color = vec3(0.55, 0.57, 0.60);
uniform vec3 behind : source_color = vec3(0.16, 0.18, 0.21);
uniform float storey = 3.5;  // m
uniform float girth = 47.0;  // m round

const vec3 GLOWS[4] = vec3[4](
	vec3(0.95, 0.22, 0.55), vec3(0.32, 0.35, 0.98), vec3(1.0, 0.62, 0.22), vec3(0.20, 0.78, 0.82));

varying vec3 v_at;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

void vertex() {
	v_at = VERTEX;
}

void fragment() {
	float round_it = atan(v_at.x, v_at.z) / 6.28318 + 0.5;
	vec2 at = vec2(round_it * girth, v_at.y);
	vec2 cell = vec2(floor(at.x / 1.68), floor(at.y / storey));
	vec2 q = vec2(fract(at.x / 1.68), fract(at.y / storey));
	float slab = 1.0 - smoothstep(0.10, 0.13, q.y);
	float post = 1.0 - smoothstep(0.03, 0.05, min(q.x, 1.0 - q.x));
	// the mesh: rings close together, thinner seen from the side
	float px = fwidth(at.y);
	float ring = mix(0.5 + 0.5 * sin(at.y * 62.0), 0.5, clamp(px * 14.0, 0.0, 1.0));
	vec3 skin = metal * mix(0.82, 1.1, ring);
	float seen = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 0.7) * 0.55;
	vec3 room = mix(behind, metal * 0.7, max(slab, post * 0.6));
	ALBEDO = mix(skin, room, seen) * (1.0 - 0.75 * evening);
	METALLIC = 0.35;
	ROUGHNESS = 0.42;
	float drift = round_it * 4.0 + v_at.y * 0.035 + TIME * 0.05;
	int k = int(floor(drift)) & 3;
	vec3 glow = mix(GLOWS[k], GLOWS[(k + 1) & 3], smoothstep(0.0, 1.0, fract(drift)));
	float home = hash21(cell);
	float lit = step(0.32, home) * (0.55 + 0.45 * fract(home * 17.0));
	float open = (1.0 - slab) * (1.0 - post);
	vec3 warm = mix(glow, vec3(1.0, 0.78, 0.48), step(0.86, home));
	EMISSION = (warm * warm * lit * open * 0.75 + glow * glow * 0.2) * mix(0.75, 1.15, ring) * smoothstep(0.2, 1.0, evening);
}
