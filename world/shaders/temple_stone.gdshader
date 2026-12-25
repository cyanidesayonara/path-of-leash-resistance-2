shader_type spatial;
// The basilica's sandstone (docs/specs/sagrada-familia.md): courses, soot in
// the lee and, on a tower, the rows of slanted slots the bells were to be
// heard through. UV is (slots round the tower, m up it); 0 on a plain wall.

uniform vec3 stone_color : source_color = vec3(0.85, 0.75, 0.6);
uniform vec3 slot_color : source_color = vec3(0.2, 0.16, 0.12);
uniform float slotted : hint_range(0.0, 1.0) = 0.0;
uniform float slots_from = 14.0; // m up a tower
uniform float slot_every = 3.4; // m

varying vec3 v_at;
varying vec3 v_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float along = abs(v_normal.x) > abs(v_normal.z) ? v_at.z : v_at.x;
	vec2 q = vec2(along / 1.3, v_at.y / 0.62);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 fw = max(fwidth(q), 1e-4);
	float told = 1.0 - smoothstep(0.25, 0.8, max(fw.x, fw.y));
	float shade = 1.0 + (hash21(floor(q)) - 0.5) * 0.16 * told;
	vec2 edge = min(fract(q), 1.0 - fract(q)) * vec2(1.3, 0.62);
	float joint = 1.0 - smoothstep(0.008, 0.03 + max(fw.x, fw.y) * 0.5, min(edge.x, edge.y));
	vec3 col = stone_color * shade * (1.0 - 0.22 * joint * told);
	col *= mix(0.86, 1.05, smoothstep(0.0, 26.0, v_at.y));
	float rows = (UV.y - slots_from) / slot_every;
	vec2 slot = vec2(abs(fract(UV.x) - 0.5) * 2.0, fract(rows));
	float open = (1.0 - smoothstep(0.42, 0.56, slot.x)) * smoothstep(0.1, 0.16, slot.y);
	open *= 1.0 - smoothstep(0.8, 0.86, slot.y);
	// stone lids across the opening, tilted to throw the sound down
	open *= mix(0.55, 1.0, step(0.35, fract(slot.y * 7.0))) * step(0.0, rows) * slotted;
	ALBEDO = mix(col, slot_color, open);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
