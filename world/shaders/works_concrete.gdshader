shader_type spatial;
// The power station's concrete (docs/specs/sant-adria.md): poured a band at a
// time, each a shade off the last, stained red by the rain that ran through
// its iron, sprayed on as high as a hand goes. A hall gets its strips of
// barred windows too.

#include "res://world/shaders/graffiti.gdshaderinc"

uniform vec3 concrete : source_color = vec3(0.71, 0.66, 0.59);
uniform vec3 rust : source_color = vec3(0.50, 0.24, 0.19);
uniform vec3 dark : source_color = vec3(0.12, 0.12, 0.13);
uniform float tagged = 0.0; // m up the wall the spray cans reached
uniform vec3 about = vec3(0.0); // x, z and radius of a round wall; 0 for flat
uniform float strips = 0.0; // m, the roof of a hall with windows; 0 for none

varying vec3 v_at;
varying vec3 v_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x);
	float b = mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// A strip of windows in bays of 8 m, three to a bay: how much of the pixel is
// one, and whether it is bricked, barred or broken.
vec3 strip(vec3 col, float along, float y, float low, float tall, vec2 fw) {
	float bay = 8.0;
	float in_bay = mod(along + 4.0, bay);
	float id = floor((along + 4.0) / bay);
	vec2 off = abs(vec2(in_bay - bay * 0.5, y - low - tall * 0.5)) - vec2(3.2, tall * 0.5);
	float hole = 1.0 - smoothstep(-fw.x, fw.x, max(off.x, off.y));
	float h = gr_hash(vec2(id, low));
	vec2 pane = abs(fract(vec2(in_bay / 0.62, (y - low) / 0.8)) - 0.5);
	float bars = smoothstep(0.42, 0.42 + fw.x * 2.0, max(pane.x, pane.y));
	float broken = step(0.35, gr_hash(floor(vec2((along + 400.0) / 0.62, y / 0.8))));
	vec3 glass = mix(vec3(0.24, 0.27, 0.27), dark, broken);
	glass = mix(glass, vec3(0.19, 0.18, 0.16), bars * (1.0 - smoothstep(0.15, 0.5, fw.x)));
	vec3 shut = concrete * 0.86 * (0.95 + 0.1 * step(0.5, fract(y / 0.4)));
	return mix(col, h < 0.28 ? shut : glass, hole);
}

void fragment() {
	bool side = abs(v_normal.x) > abs(v_normal.z);
	float along = side ? v_at.z : v_at.x;
	float round_by = 0.0;
	if (about.z > 0.0) {
		vec2 off = v_at.xz - about.xy;
		round_by = atan(off.x, off.y);
		along = round_by * about.z;
	}
	vec2 fw = vec2(fwidth(v_at.y));
	fw.x = max(length(vec2(fwidth(v_at.x), fwidth(v_at.z))), 1e-4);
	fw.y = max(fw.y, 1e-4);
	float y = v_at.y;
	float up = abs(v_normal.y);
	vec3 col = concrete * (0.93 + 0.14 * noise(vec2(along * 0.12, y * 0.35)));
	// the pours: broad bands, and thin boards in them up close
	float wave = y + 0.12 * noise(vec2(along * 0.15, y * 0.1));
	float pour = hash21(vec2(floor(wave / 1.25), 3.0));
	col *= 1.0 + (pour - 0.5) * 0.16 * (1.0 - smoothstep(0.6, 1.6, fw.y));
	float lap = fract(wave / 1.25) * 1.25;
	col *= 1.0 - 0.16 * (1.0 - smoothstep(0.02, 0.06 + fw.y, lap)) * (1.0 - smoothstep(0.1, 0.5, fw.y));
	float board = hash21(vec2(floor(wave / 0.18), 9.0));
	col *= 1.0 + (board - 0.5) * 0.07 * (1.0 - smoothstep(0.03, 0.12, fw.y));
	// iron: a wide red wash on one flank and thin runs down from it
	float wash = smoothstep(0.5, 0.85, noise(vec2(along * 0.085 + 3.0, y * 0.035 + 1.0)));
	float runs = noise(vec2(along * 1.9, y * 0.05)) * noise(vec2(along * 0.5, 4.0));
	col = mix(col, rust * 1.25, wash * 0.5);
	col = mix(col, rust * 0.8, smoothstep(0.42, 0.72, runs) * 0.42);
	// soot and damp
	col *= 1.0 - 0.22 * smoothstep(0.55, 0.9, noise(vec2(along * 0.7 + 9.0, y * 0.12)));
	if (strips > 0.0 && up < 0.5 && !side) {
		col = strip(col, along, y, strips - 4.4, 2.6, fw);
		col = strip(col, along, y, strips - 11.6, 2.6, fw);
	}
	if (tagged > 0.0 && up < 0.5) {
		float off = side ? v_at.x : v_at.z;
		float wall = about.z > 0.0 ? about.x * 0.13 : floor(off * 0.31 + 7.0);
		col = graffiti(col, vec2(along + 400.0, y - 0.15), tagged, wall);
	}
	ALBEDO = col;
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
}
