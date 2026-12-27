shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// What hangs over a festival street (docs/specs/festa-de-gracia.md, The
// streets): it sways, and it opens up between a camera and whoever it looks
// at, so a canopy never hides the walk.

uniform vec3 seen[4]; // world, the dogs and humans; unused ones far below
uniform float hole = 3.4; // m, the opening's radius about each of them
uniform float near_cut = 5.5; // m from the camera nothing hangs
uniform float sway = 0.07; // rad
uniform float glow = 0.5; // the bulbs inside, for the evening

varying vec3 tint;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float beat = TIME * 1.1 + at.x * 0.9 + at.z * 0.7;
	// the cords, whose alpha is 0, stay where they are
	VERTEX.x += VERTEX.y * sin(beat) * sway * COLOR.a;
	VERTEX.z += VERTEX.y * cos(beat * 0.83) * sway * COLOR.a;
	tint = COLOR.rgb;
}

float speckle(vec2 at) {
	return fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (!IN_SHADOW_PASS) {
		float keep = smoothstep(near_cut - 1.5, near_cut + 1.0, length(VERTEX));
		for (int i = 0; i < 4; i++) {
			vec3 to = (VIEW_MATRIX * vec4(seen[i], 1.0)).xyz;
			float along = dot(VERTEX, to) / max(dot(to, to), 0.01);
			if (along > 0.0 && along < 1.02) {
				float off = length(VERTEX - to * along);
				keep = min(keep, smoothstep(0.75, 1.0, off / (hole * max(along, 0.15))));
			}
		}
		if (keep <= speckle(FRAGCOORD.xy)) {
			discard;
		}
	}
	ALBEDO = tint;
	EMISSION = tint * glow;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = tint * 0.35; // paper lets the sun through
}
