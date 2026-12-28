shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// The Mediterranean, and any still water in the city. With a `shore` (world
// xz: a unit normal out to sea, the waterline's distance, 1 where it is
// straight as a wall and 2 where it bends as a beach does) it is pale and
// clear over sand, deepens outward, and rolls in with foam that breaks on
// the beach. Without one it is a pond or a basin: one depth, small ripples
// and a net of light on the bottom.

uniform vec3 shallow_color : source_color = vec3(0.26, 0.5, 0.47);
uniform vec3 mid_color : source_color = vec3(0.08, 0.34, 0.4);
uniform vec3 deep_color : source_color = vec3(0.03, 0.18, 0.3);
uniform vec3 foam_color : source_color = vec3(0.93, 0.94, 0.9);
uniform vec3 pool_color : source_color = vec3(0.16, 0.43, 0.46);

#include "res://world/shaders/shoreline.gdshaderinc"

instance uniform vec4 shore = vec4(0.0, 1.0, 0.0, 0.0);
// a cove's: the beach on its west and on its east (shore_round)
instance uniform vec4 corner_w = vec4(0.0);
instance uniform vec4 corner_e = vec4(0.0);

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float waves(vec2 p, float t, float sea) {
	float h = noise(p * 1.4 + vec2(t * 0.35, -t * 0.5)) + noise(p * 2.9 - vec2(t * 0.5, t * 0.3)) * 0.5;
	h += sin(p.y * 0.9 + t * 1.1 + noise(p * 0.2) * 3.0) * 0.55 * sea;
	return h;
}

// A net of bright lines, as light through ripples draws on the bottom.
float caustics(vec2 p, float t) {
	float a = abs(noise(p * 1.9 + t * 0.32) - 0.5);
	float b = abs(noise(p * 2.3 - t * 0.27 + 11.0) - 0.5);
	return smoothstep(0.09, 0.0, a) * 0.6 + smoothstep(0.08, 0.0, b) * 0.6;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz;
	float sea = min(shore.w, 1.0);
	float along = dot(w, vec2(shore.y, -shore.x));
	float out_m = dot(w, shore.xy) - shore.z - step(1.5, shore.w) * shore_bay(along);
	float seam = 1.0;  // foam gives out where the waves of two shores meet
	vec2 west = shore_round(w, corner_w);
	if (corner_w.w > 0.0) {
		seam = smoothstep(0.0, 4.0, abs(west.y - out_m));
	}
	if (corner_w.w > 0.0 && west.y < out_m) {
		along = west.x;
		out_m = west.y;
	}
	vec2 east = shore_round(w, corner_e);
	if (corner_e.w > 0.0) {
		seam *= smoothstep(0.0, 4.0, abs(east.y - out_m));
	}
	if (corner_e.w > 0.0 && east.y < out_m) {
		along = east.x;
		out_m = east.y;
	}
	// and the depth goes over smoothly, not by a crease
	out_m -= 1.2 * (1.0 - seam) * (1.0 - seam) * step(0.5, corner_w.w + corner_e.w);
	vec2 p = mix(w, vec2(along, out_m), sea);
	float t = TIME;
	float px = length(fwidth(w));
	float detail = 1.0 - smoothstep(0.08, 0.5, px);

	float e = 0.06;
	float h0 = waves(p, t, sea);
	float hx = waves(p + vec2(e, 0.0), t, sea);
	float hz = waves(p + vec2(0.0, e), t, sea);
	vec2 slope = vec2(h0 - hx, h0 - hz) * mix(0.35, 0.9, sea) * detail;
	vec3 top = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (top.y > 0.9) {
		vec2 xz = mix(slope, shore.xy * slope.y + vec2(shore.y, -shore.x) * slope.x, sea);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(xz.x, 1.0, xz.y)), 0.0)).xyz);
	}

	float depth = out_m + (noise(vec2(along * 0.12, out_m * 0.3)) - 0.5) * 3.0;
	vec3 col = mix(shallow_color, mid_color, smoothstep(0.0, 5.0, depth));
	col = mix(col, deep_color, smoothstep(4.0, 14.0, depth));
	col = mix(pool_color, col, sea);
	float clear = mix(0.55, 1.0 - smoothstep(0.0, 6.0, depth), sea);
	col += caustics(w, t) * clear * vec3(0.1, 0.13, 0.11) * detail;
	col *= 0.92 + 0.13 * h0;

	// Lines of foam roll in, break up and thin as they come.
	float ride = out_m * 0.62 + t * 0.55 + noise(vec2(along * 0.09, 2.0)) * 5.0;
	float crest = smoothstep(0.86, 0.99, sin(ride) * 0.5 + 0.5);
	float broken = smoothstep(0.35, 0.65, noise(vec2(along * 0.7, out_m * 2.2 + t * 0.5)));
	float roll = crest * broken * seam * (1.0 - smoothstep(4.0, 9.0, out_m));
	float wash = (1.0 - smoothstep(0.0, 1.1, out_m)) * smoothstep(0.35, 0.7, noise(w * 3.5 + t * 0.2));
	float foam = clamp((roll * 0.8 + wash * 0.55) * sea, 0.0, 1.0);

	// Grazing water takes the sky.
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, vec3(0.55, 0.68, 0.76), graze * 0.45);
	ALBEDO = mix(col, foam_color, foam);
	ROUGHNESS = mix(0.14, 0.7, foam);
	SPECULAR = mix(0.5, 0.15, foam);
}
