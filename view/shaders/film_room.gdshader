shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// A film set baked by tools/sculpt/room.py (docs/specs/cutscenes.md, Sets):
// COLOR is the paint (sRGB), UV and UV2.x the soft light that reaches the
// vertex, UV2.y the gloss, or which pattern to draw. The sun is live, on top.

uniform float soft = 1.0;  // the baked light's strength
uniform vec3 warm : source_color = vec3(1.0, 0.98, 0.95);

varying vec3 v_at;
varying float v_kind;

vec3 paint(vec3 c) {
	return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}

float cover(float d, float px) {
	return clamp(0.5 - d / max(px, 1e-5), 0.0, 1.0);
}

// Mosaic hidràulic: 20 cm cement tiles, four to a rosette, a border round
// the room. A pattern of our own.
vec3 tiles(vec2 p, float px, out float grout) {
	const float S = 0.2;
	vec3 cream = vec3(0.92, 0.85, 0.70);
	vec3 red = vec3(0.66, 0.22, 0.15);
	vec3 slate = vec3(0.17, 0.29, 0.38);
	vec3 gold = vec3(0.86, 0.58, 0.22);
	vec2 q = p / S;
	float f = px / S;
	vec2 edge = min(p - vec2(-3.0, -2.6), vec2(3.0, 2.2) - p) / S;
	float rim = min(edge.x, edge.y);
	vec2 cell = fract(q) - 0.5;
	vec3 col;
	if (rim < 1.0) {
		col = slate;
	} else if (rim < 2.0) {
		float along = edge.x < edge.y ? q.y : q.x;
		float up = rim - 1.0;
		float tooth = abs(fract(along * 2.0) - 0.5) * 2.0;
		col = mix(cream, red, cover(tooth - (1.0 - up) * 1.05 + 0.05, f * 3.0));
		col = mix(col, slate, max(cover(up - 0.09, f), cover(0.91 - up, f)));
	} else {
		vec2 r = abs(fract(q * 0.5) - 0.5) * 2.0;  // 0 at a rosette's edge, 1 at its middle
		vec2 m = 1.0 - r;
		float ring_ = length(m);
		float a = atan(m.y, m.x);
		float petal = ring_ - 0.62 * pow(abs(sin(a * 2.0)), 0.7) - 0.06;
		col = cream;
		col = mix(col, slate, cover(petal, f * 1.5));
		col = mix(col, gold, cover(petal + 0.17, f * 1.5));
		col = mix(col, cream, cover(ring_ - 0.2, f));
		col = mix(col, red, cover(ring_ - 0.13, f));
		float star = max(r.x + r.y, max(r.x, r.y) * 1.42);
		col = mix(col, red, cover(star - 0.56, f * 1.5));
		col = mix(col, cream, cover(star - 0.38, f * 1.5));
		col = mix(col, slate, cover(star - 0.22, f * 1.5));
	}
	// each poured and worn on its own
	float wear = fract(sin(dot(floor(q), vec2(12.99, 78.23))) * 43758.5);
	col *= 0.93 + 0.11 * wear;
	grout = max(cover(0.012 - (0.5 - abs(cell.x)), f), cover(0.012 - (0.5 - abs(cell.y)), f));
	return mix(col, vec3(0.62, 0.55, 0.47), grout * 0.8);
}

// PoLR 1's kilim: indigo, cream and mustard.
vec3 kilim(vec2 p, float px) {
	vec3 indigo = vec3(0.23, 0.27, 0.46);
	vec3 cream = vec3(0.94, 0.87, 0.73);
	vec3 gold = vec3(0.87, 0.62, 0.20);
	vec3 brick = vec3(0.72, 0.29, 0.21);
	vec2 q = (p - vec2(-0.5, -0.72)) / vec2(1.25, 0.78);  // -1 to 1
	vec2 s = floor(q * vec2(50.0, 78.0) + 0.5) / vec2(50.0, 78.0);  // it is woven: steps
	float side = abs(s.x);
	vec3 col = brick;
	if (side > 0.93) {
		col = indigo;
	} else if (side > 0.8) {
		col = abs(fract(s.y * 4.5) - 0.5) * 2.0 > (side - 0.8) / 0.13 ? cream : indigo;
	} else if (side > 0.74) {
		col = gold;
	} else {
		vec2 d = vec2(fract(s.x / 0.74 * 1.5 + 0.5) - 0.5, s.y * 0.5);
		float big = abs(d.x) * 2.0 + abs(d.y) * 2.0;
		col = big < 0.2 ? brick : big < 0.38 ? gold : big < 0.5 ? cream : big < 0.86 ? indigo : big < 0.94 ? cream : brick;
	}
	if (abs(s.y) > 0.95) {
		col = indigo;
	}
	float thread = sin(p.y * 620.0) * sin(p.x * 310.0);
	return col * (1.0 + 0.07 * thread * (1.0 - smoothstep(0.002, 0.005, px)));
}

// A plaza's big stone slabs, laid in broken rows, no two cut from one block.
float slabs(vec2 p, float px, out float joint) {
	vec2 q = p / vec2(0.8, 0.4);
	q.x += 0.5 * mod(floor(q.y), 2.0) + 0.17 * mod(floor(q.y), 3.0);
	vec2 d = (0.5 - abs(fract(q) - 0.5)) * vec2(0.8, 0.4);
	joint = cover(min(d.x, d.y) - 0.006, px);
	float tone = fract(sin(dot(floor(q), vec2(41.3, 289.1))) * 43758.5);
	return (0.9 + 0.14 * tone) * mix(1.0, 0.72, joint);
}

void vertex() {
	v_at = VERTEX;
	v_kind = UV2.y;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float px = max(length(dFdx(v_at.xz)), length(dFdy(v_at.xz)));
	float gloss = clamp(v_kind, 0.0, 1.0);
	if (v_kind > 3.5) {
		float joint;
		col *= slabs(v_at.xz, px, joint);
		gloss = 0.12;
	} else if (v_kind > 2.5) {
		col = kilim(v_at.xz, px);
		gloss = 0.0;
	} else if (v_kind > 1.5) {
		float grout;
		col = tiles(v_at.xz, px, grout);
		gloss = 0.55 * (1.0 - grout);
	}
	vec3 light = vec3(UV, UV2.x) * soft;
	light = light / (1.0 + light * 0.35);  // a lamp's shade does not burn out
	ALBEDO = paint(col);
	light *= warm;
	// the web adds light as the screen encodes it, so it gets it encoded
	EMISSION = ALBEDO * (OUTPUT_IS_SRGB ? pow(light, vec3(1.0 / 2.2)) : light);  // baked light
	ROUGHNESS = mix(0.95, 0.25, gloss);
	SPECULAR = mix(0.15, 0.5, gloss);
}
