// The city seen from a mountaintop (docs/specs/tibidabo.md, Hilltop): one flat
// sheet with the streets, the Diagonal, the parks and the sea painted on it,
// and, with `blocks` on, the Eixample's blocks standing on it. Lit by the
// scene's sun but unshaded, as the skyline is, and hazed by how far off it is.
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform bool blocks = false;
uniform vec3 shade_color : source_color = vec3(0.55, 0.6, 0.72);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.91, 0.85, 0.75);
uniform vec3 to_sun = vec3(-0.5, 0.7, 0.3);
uniform vec3 street_color : source_color = vec3(0.52, 0.5, 0.48);
uniform vec3 woods_color : source_color = vec3(0.3, 0.38, 0.22);
uniform vec3 sea_color : source_color = vec3(0.27, 0.5, 0.6);
uniform float pitch = 40.0;  // m, a block and its street
uniform float town_z = 330.0;  // where the woods end
uniform float shore_z = 1300.0;  // and the sea begins
uniform float haze_from = 0.0005;  // share of haze a metre adds

varying vec3 at;
varying vec3 facing;
varying vec4 own;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	own = INSTANCE_CUSTOM;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

vec3 ground(vec2 p, float blur) {
	// a cape of woods, the town, the beach, the sea
	float edge = town_z - 40.0 + 0.16 * abs(p.x - 85.0) + 24.0 * sin(p.x / 90.0);
	float shore = shore_z + 60.0 * sin(p.x / 420.0);
	vec3 woods = woods_color * (0.72 + 0.34 * soft(p / 26.0) + 0.22 * soft(p / 7.0));
	vec2 cell = floor(p / pitch);
	vec3 town = mix(vec3(0.5, 0.4, 0.32), vec3(0.56, 0.5, 0.42), hash(cell));
	town = hash(cell + 7.0) > 0.93 ? woods_color * 1.25 : town;
	vec2 in_cell = abs(fract(p / pitch) - 0.5);
	float street = smoothstep(0.375, 0.385 + blur, max(in_cell.x, in_cell.y));
	town = mix(town, street_color, street * (1.0 - clamp(blur * 3.0, 0.0, 0.6)));
	vec3 col = mix(woods, town, smoothstep(edge, edge + 12.0, p.y));
	col = mix(col, vec3(0.86, 0.78, 0.6), smoothstep(shore - 26.0, shore - 22.0, p.y));
	return mix(col, sea_color, smoothstep(shore, shore + 4.0, p.y));
}

void fragment() {
	vec3 col;
	if (blocks) {
		// own: roof or wall tint, and how high the block is
		col = mix(vec3(0.66, 0.53, 0.4), vec3(0.76, 0.66, 0.52), own.x);
		if (facing.y > 0.5) {
			col = mix(vec3(0.6, 0.29, 0.19), vec3(0.62, 0.44, 0.32), own.x);
			vec2 inside = abs(fract(at.xz / pitch) - 0.5);
			// each block's courtyard, green in some
			vec3 yard = own.y > 0.6 ? woods_color * 1.15 : vec3(0.5, 0.45, 0.4);
			col = mix(yard, col, smoothstep(0.15, 0.17, max(inside.x, inside.y)));
		} else {
			float floors = fract((at.y + 90.0) / 2.6);
			col *= floors < 0.35 ? 0.86 : 1.0;
		}
	} else {
		float blur = fwidth(at.x / pitch) + fwidth(at.z / pitch);
		col = ground(at.xz, blur);
	}
	float lit = smoothstep(-0.15, 0.55, dot(normalize(facing), normalize(to_sun)));
	col *= mix(shade_color, sun_color, lit);
	float far = distance(at, CAMERA_POSITION_WORLD);
	ALBEDO = mix(col, haze_color, clamp(1.0 - exp(-far * haze_from), 0.0, 0.95));
}
