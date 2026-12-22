shader_type spatial;
render_mode cull_disabled;
// The cloth of a festival king: a woven ground with gold sprigs in rows, a
// gold hem and a gold trim (GegantFigure). Laid out by the angle round him
// and the height, before he bends, so a fold carries its pattern.

uniform vec3 ground : source_color = vec3(0.17, 0.3, 0.5);
uniform vec3 thread : source_color = vec3(0.9, 0.69, 0.24);
uniform vec3 warning : source_color = vec3(0.96, 0.65, 0.14);
uniform float warn = 0.0;
uniform float hem = 0.0;  // m, how high the gold hem reaches; 0 for none
uniform float across = 14.0;  // sprigs round him
uniform float rows = 3.6;  // sprigs a meter
uniform float trim = 0.0;  // m, half the gold down his front
uniform bool window = false;  // what a carrier looks out of

varying vec3 v_at;

void vertex() {
	v_at = VERTEX;
}

float sprig(vec2 q) {
	float r = length(q);
	float a = atan(q.x, q.y);
	float petals = 0.2 + 0.13 * cos(4.0 * a);
	float flower = smoothstep(petals + 0.03, petals, r) - smoothstep(0.09, 0.06, r);
	float ring = smoothstep(0.035, 0.015, abs(r - 0.385)) * step(0.35, abs(sin(4.0 * a)));
	return clamp(flower + ring, 0.0, 1.0);
}

void fragment() {
	float turn = atan(v_at.x, -v_at.z);
	vec2 q = vec2(turn / 6.28318 * across, v_at.y * rows);
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0);
	vec2 cell = fract(q) - 0.5;
	// far off, the sprigs run together into what they add up to
	float seen = clamp(1.4 - fwidth(q.y) * 7.0, 0.0, 1.0);
	float gold = mix(0.2, sprig(cell), seen) * step(hem + 0.02, v_at.y);
	// the hem: a band, a row of beads in it, and a line over it
	float bead = length(vec2(fract(turn / 6.28318 * across * 3.0) - 0.5, (v_at.y - hem * 0.52) * 9.0));
	float band = step(v_at.y, hem) * smoothstep(0.2, 0.26, bead);
	band += smoothstep(0.018, 0.012, abs(v_at.y - hem - 0.06)) * step(0.001, hem);
	gold = max(gold, clamp(band, 0.0, 1.0));
	float front = step(v_at.z, 0.0);
	gold = max(gold, front * smoothstep(trim, trim - 0.008, abs(v_at.x)) * step(0.001, trim));
	vec3 coat = mix(ground, thread, gold);
	// the weave, close up
	vec2 w = vec2(turn * 150.0, v_at.y * 260.0);
	float near = clamp(1.0 - fwidth(w.y) * 0.35, 0.0, 1.0);
	coat *= 1.0 + 0.08 * near * sin(w.x) * sin(w.y);
	coat = mix(coat, warning, warn * (1.0 - 0.45 * gold));
	float glass = 0.0;
	if (window) {
		vec2 at = (v_at.xy - vec2(0.0, 1.62)) / vec2(0.17, 0.1);
		float box = max(abs(at.x), abs(at.y));
		glass = front * step(box, 1.0);
		float bars = max(smoothstep(0.9, 1.0, abs(sin(v_at.x * 90.0))), smoothstep(0.9, 1.0, abs(sin(v_at.y * 90.0))));
		coat = mix(coat, mix(vec3(0.012), thread * 0.35, bars), glass);
		coat = mix(coat, thread, front * step(box, 1.14) * (1.0 - glass));
	}
	if (OUTPUT_IS_SRGB) {
		coat = pow(coat, vec3(1.0 / 2.2));
	}
	ALBEDO = coat;
	METALLIC = 0.45 * gold * (1.0 - glass);
	ROUGHNESS = mix(0.86, 0.38, gold * (1.0 - glass));
	SPECULAR = 0.4;
}
