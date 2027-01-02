shader_type canvas_item;
// The small map's sheet (ui/mini_map.gd): the barri's picture round `center`, turned so
// that up is `ahead`, cut out as a disc with a navy rim and a thin cream line.

uniform sampler2D plan : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 room = vec4(0.0, 0.0, 1.0, 1.0); // its corner and its size, m
uniform vec2 center = vec2(0.0);
uniform vec2 ahead = vec2(0.0, -1.0);
uniform float span = 60.0; // m across
uniform vec3 beyond : source_color = vec3(0.73, 0.69, 0.62);
uniform vec3 rim : source_color = vec3(0.04, 0.08, 0.19);
uniform vec3 line : source_color = vec3(1.0, 0.95, 0.84);

vec3 plan_at(vec2 p) {
	vec2 uv = (p - room.xy) / room.zw;
	vec2 in_it = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return mix(beyond, texture(plan, uv).rgb, in_it.x * in_it.y);
}

void fragment() {
	vec2 q = UV - 0.5;
	vec2 right = vec2(-ahead.y, ahead.x);
	vec2 p = center + (right * q.x - ahead * q.y) * span;
	vec3 here = plan_at(p);
	// houses throw a small shade, so that the streets read at a glance
	vec3 by = plan_at(p + (-right + ahead) * 0.9);
	here *= 1.0 - 0.28 * clamp(dot(here - by, vec3(1.0)), 0.0, 1.0);
	float r = length(q) * 2.0;
	float px = fwidth(r);
	here = mix(here, line, smoothstep(0.935 - px, 0.935 + px, r));
	here = mix(here, rim, smoothstep(0.95 - px, 0.95 + px, r));
	COLOR = vec4(here, (1.0 - smoothstep(1.0 - 2.0 * px, 1.0, r)) * COLOR.a * 0.96);
}
