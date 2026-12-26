// The skyline's painted backdrops (backlog 49, SkylineLandmarks): one
// material per landmark, lit by the scene's sun direction but unshaded, so
// the far city reads as a painted layer behind the play.
// Vertex COLOR: r = tone (0.5 is the colour as given), g = pattern / 8,
// b = extra haze for a part set further back, a = which colour (0 base,
// 1/3 accent, 2/3 accent2).
// UV.y = height in the landmark, 0 at its foot, 1 at its top; UV2 = metres
// across and up the part, for the patterns.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 base_color : source_color = vec3(0.85, 0.75, 0.6);
uniform vec3 accent_color : source_color = vec3(0.45, 0.55, 0.4);
uniform vec3 accent2_color : source_color = vec3(0.7, 0.35, 0.3);
uniform vec3 shade_color : source_color = vec3(0.55, 0.6, 0.72);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.91, 0.85, 0.75);
// How far off it stands: the share of haze over the whole landmark.
uniform float aerial = 0.35;
uniform float night = 0.0;  // 1 after dark, with somebody home here and there
// Towards the sun, world space.
uniform vec3 to_sun = vec3(-0.5, 0.7, 0.3);

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 0 where a pattern darkens the stone, 1 elsewhere.
float pattern(int id, vec2 m) {
	if (id == 1) {
		// Spire openings: rows of small slots up the tower.
		vec2 c = vec2(fract(m.x / 1.4), fract(m.y / 3.2));
		return (c.x > 0.35 && c.x < 0.65 && c.y > 0.2 && c.y < 0.75) ? 0.55 : 1.0;
	}
	if (id == 2) {
		// Stone courses and crenels along a wall top.
		return fract(m.y / 1.6) < 0.12 ? 0.82 : 1.0;
	}
	if (id == 3) {
		// Windows in a grid.
		vec2 c = vec2(fract(m.x / 3.0), fract(m.y / 3.6));
		return (c.x > 0.3 && c.x < 0.7 && c.y > 0.3 && c.y < 0.8) ? 0.62 : 1.0;
	}
	if (id == 4) {
		// Woods on a hillside: dapples of darker and lighter canopy.
		vec2 cell = floor(m / 4.0);
		float n = hash(cell) * 0.6 + hash(floor(m / 9.0)) * 0.4;
		return 0.8 + n * 0.32;
	}
	if (id == 5) {
		// Louvres on a round tower: fine horizontal bands.
		return fract(m.y / 1.1) < 0.4 ? 0.8 : 1.0;
	}
	return 1.0;
}

void fragment() {
	int which = int(round(COLOR.a * 3.0));
	vec3 albedo = which == 0 ? base_color : (which == 1 ? accent_color : accent2_color);
	albedo *= 0.7 + COLOR.r * 0.6;
	albedo *= pattern(int(round(COLOR.g * 8.0)), UV2);
	float lit = smoothstep(-0.15, 0.55, dot(normalize(world_normal), normalize(to_sun)));
	vec3 col = albedo * mix(shade_color, sun_color, lit);
	// Haze settles low: the foot of a landmark fades into the city's air.
	float haze = clamp(aerial * (0.6 + 0.55 * (1.0 - UV.y)) + COLOR.b, 0.0, 0.92);
	ALBEDO = mix(col, haze_color, haze);
	if (night > 0.0) {
		vec2 room = UV2 / vec2(3.0, 3.6);
		vec2 in_room = fract(room);
		float home = step(0.72, hash(floor(room) + 3.0));
		float pane = step(0.3, in_room.x) * step(in_room.x, 0.7) * step(0.3, in_room.y) * step(in_room.y, 0.8);
		float built = int(round(COLOR.g * 8.0)) == 4 ? 0.0 : 1.0;
		ALBEDO += vec3(0.95, 0.62, 0.30) * home * pane * built * night * 0.55;
	}
}
