shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
#include "res://world/shaders/worn.gdshaderinc"
// The Rambla's waves (docs/specs/barri-style.md, Ground): square slabs in two
// tones, laid so that long waves roll across the walk toward the sea.

uniform vec3 light_color : source_color = vec3(0.7, 0.63, 0.53);
uniform vec3 dark_color : source_color = vec3(0.47, 0.4, 0.34);
uniform vec3 joint_color : source_color = vec3(0.33, 0.3, 0.27);
uniform bool turned = false; // the walk runs along z, not x
uniform float slab = 0.4; // m
uniform float wave = 2.4; // m from one dark wave to the next
uniform float swing = 0.62; // m a wave bends either way
uniform float reach = 4.8; // m across the walk from one bend to the next
uniform float grime : hint_range(0.0, 1.0) = 0.4;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_pos = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 w = v_world_pos.xz;
	vec2 q = turned ? w.yx : w;
	float bent = (q.x + swing * sin(q.y * TAU / reach)) / wave;
	float bent_fw = max(length(vec2(dFdx(bent), dFdy(bent))), 1e-5);
	// Half of each wave is dark: how far in, over the pixel's own width.
	float in_dark = 0.25 - abs(fract(bent) - 0.5);
	float dark = clamp(in_dark / max(bent_fw, 0.012) + 0.5, 0.0, 1.0);
	dark = mix(dark, 0.5, smoothstep(0.3, 0.9, bent_fw));

	vec2 tiled = q / slab;
	vec2 fw = max(vec2(length(vec2(dFdx(tiled.x), dFdy(tiled.x))),
			length(vec2(dFdx(tiled.y), dFdy(tiled.y)))), 1e-5);
	vec2 told = 1.0 - smoothstep(vec2(0.2), vec2(0.6), fw);
	vec2 to_edge = 0.5 - abs(fract(tiled) - 0.5);
	vec2 line = clamp((0.012 + fw * 0.5 - to_edge) / max(fw, 0.006), 0.0, 1.0);
	line *= min(vec2(1.0), 0.024 / fw);
	line = mix(vec2(0.024), line, told);

	vec3 col = mix(light_color, dark_color, dark);
	col *= 1.0 + (hash21(floor(tiled)) - 0.5) * 0.1 * min(told.x, told.y);
	col *= 1.0 + (value_noise(w * 2.1) - 0.5) * 0.08;
	col = worn(col, w, grime);
	col = mix(col, joint_color, max(line.x, line.y) * 0.7);

	float matte = 0.82;
	float shine = 0.2;
	rain_on(v_world_pos.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
