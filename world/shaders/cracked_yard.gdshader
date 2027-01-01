shader_type spatial;

#include "res://world/shaders/unfolded.gdshaderinc"
#include "res://world/shaders/wet.gdshaderinc"
// A yard nobody has swept in fifteen years (docs/specs/sant-adria.md): cast
// concrete in big bays, cracked across, patched with tar, stained with rust
// and oil, moss and grass in every joint, a tag here and there.

#include "res://world/shaders/graffiti.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.60, 0.58, 0.55);
uniform vec3 moss : source_color = vec3(0.36, 0.42, 0.22);
uniform vec3 rust : source_color = vec3(0.46, 0.29, 0.20);
uniform float grime : hint_range(0.0, 1.0) = 0.4;

varying vec3 v_at;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(gr_hash(i), gr_hash(i + vec2(1.0, 0.0)), f.x);
	float b = mix(gr_hash(i + vec2(0.0, 1.0)), gr_hash(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

// Distance to the nearest border of a scatter of cells: a net of cracks.
float cracks(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float one = 8.0;
	float two = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(gr_hash(n + g), gr_hash(n + g + 31.7));
			float d = length(g + o - f);
			if (d < one) {
				two = one;
				one = d;
			} else if (d < two) {
				two = d;
			}
		}
	}
	return two - one;
}

void vertex() {
	v_at = laid_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 p = v_at.xz + 300.0;
	float fw = max(length(fwidth(p)), 0.001);
	float near = 1.0 - smoothstep(0.03, 0.16, fw);
	vec2 bay = vec2(5.0, 4.0);
	vec2 id = floor(p / bay);
	vec2 in_bay = p - id * bay;
	vec2 edge = min(in_bay, bay - in_bay);
	float joint = min(edge.x, edge.y);
	vec3 col = stone_color * (0.9 + 0.2 * gr_hash(id));
	col *= 0.9 + 0.2 * noise(p * 0.45);
	col *= 1.0 + (gr_hash(floor(mod(p, 128.0) * 28.0)) - 0.5) * 0.12 * near;
	// tar patches where a trench was filled
	float tar = smoothstep(0.02, 0.0, noise(p * 0.16 + 40.0) - 0.24);
	col = mix(col, stone_color * 0.45, tar * 0.75);
	// oil, and rust washed off whatever stood here
	col = mix(col, rust, smoothstep(0.62, 0.86, noise(p * 0.21 + 11.0)) * 0.5);
	col *= 1.0 - 0.45 * smoothstep(0.7, 0.85, noise(p * 0.6 + 70.0));
	// cracks: a few bays are shattered, most have one or two
	vec2 bent = p + 0.35 * vec2(noise(p * 1.3), noise(p * 1.3 + 9.0));
	float shattered = step(0.72, gr_hash(id + 5.0));
	float net = cracks(bent * mix(0.33, 0.95, shattered));
	float line = 1.0 - smoothstep(0.008, 0.02 + fw * 0.7, net);
	line = max(line, 1.0 - smoothstep(0.015, 0.035 + fw, joint));
	col *= 1.0 - 0.6 * line * mix(0.35, 1.0, near);
	// green along them
	float damp = smoothstep(0.4, 0.62, noise(p * 0.55 + 20.0));
	float from = min(joint, net * 0.8);
	float grown = (1.0 - smoothstep(0.02, 0.05 + 0.2 * noise(p * 5.0), from)) * damp;
	col = mix(col, moss * (0.75 + 0.5 * noise(p * 14.0)), grown * 0.9);
	col *= 1.0 - 0.15 * grime;
	float matte = 0.95;
	float shine = 0.12;
	rain_on(v_at.xz, dot(NORMAL, VIEW), col, matte, shine);
	ALBEDO = col;
	ROUGHNESS = matte;
	SPECULAR = shine;
}
