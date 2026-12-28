shader_type spatial;
// The tower across from Els Encants (docs/specs/poblenou.md): small panels of
// painted metal behind slats of glass, red at its feet and blue by its
// middle, paler to the tip. After dark the panels are lamps.

uniform float evening = 0.0;
uniform float tall = 46.0;  // m
uniform float girth = 50.0;  // m round
uniform float low = -23.0;  // its feet, in its own frame

const vec3 RAMP[5] = vec3[5](
	vec3(0.62, 0.05, 0.06), vec3(0.72, 0.16, 0.10), vec3(0.16, 0.20, 0.48), vec3(0.12, 0.32, 0.62), vec3(0.62, 0.74, 0.80));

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
	float up = clamp((v_at.y - low) / tall, 0.0, 1.0);
	vec2 at = vec2((atan(v_at.x, v_at.z) / 6.28318 + 0.5) * girth, v_at.y - low);
	vec2 cell = floor(at / 0.9);
	vec2 q = fract(at / 0.9);
	float pick = hash21(cell);
	// each panel a step up or down the ramp from its neighbors
	float where = clamp(up * 4.0 + (pick - 0.5) * 1.3, 0.0, 3.999);
	int k = int(floor(where));
	vec3 paint = mix(RAMP[k], RAMP[k + 1], fract(where));
	float px = max(fwidth(at.x), fwidth(at.y));
	float joint = smoothstep(0.04, 0.08 + px, min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y)));
	joint = mix(joint, 0.85, clamp(px * 1.6, 0.0, 1.0));
	float window = step(0.86, hash21(cell + 7.0));
	vec3 face = mix(paint, vec3(0.10, 0.13, 0.16), window);
	ALBEDO = mix(vec3(0.42, 0.46, 0.49), face, joint) * (1.0 - 0.6 * evening);
	METALLIC = 0.25;
	ROUGHNESS = 0.3;
	EMISSION = paint * paint * joint * (0.7 + 0.6 * pick) * 1.6 * smoothstep(0.2, 1.0, evening);
}
