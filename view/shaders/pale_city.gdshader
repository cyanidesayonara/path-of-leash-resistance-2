shader_type spatial;
render_mode unshaded, depth_prepass_alpha;
// The rest of the city, round a barri (docs/specs/skyline.md): plaster-model
// blocks in one pale tone with a breath of color in the roofs and the trees,
// shaded by the scene's sun, sinking into the haze with distance. Nothing in
// it asks to be looked at. The barri has the color.
// Instance COLOR: r = tone, g = what it is (KIND_*), b = a house's roof: 0 a
// terrace, 0.5 pitched with its ridge along x, 1 along z. Where `moving`,
// INSTANCE_CUSTOM: how far along its street it sets off (0 to 1), its speed
// (m/s) and the street's length (m).

const float KIND_TREE = 0.33;
const float KIND_CAR = 0.66;
const float PITCH = 0.45;  // m a roof rises per m across

uniform vec3 paper : source_color = vec3(0.93, 0.88, 0.79);
uniform vec3 roof_color : source_color = vec3(0.86, 0.62, 0.48);
uniform vec3 leaf_color : source_color = vec3(0.66, 0.72, 0.52);
uniform vec3 taxi_color : source_color = vec3(0.95, 0.76, 0.3);
uniform vec3 shade_color : source_color = vec3(0.6, 0.65, 0.74);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.91, 0.85, 0.75);
uniform vec3 to_sun = vec3(-0.5, 0.7, 0.3);
uniform vec4 inside = vec4(0.0, 0.0, 100.0, 100.0);  // the barri: x0, z0, x1, z1
uniform float reach = 230.0;  // m beyond it, where the last of it is gone
uniform float foot = 0.0;  // the height its walls stand on, darkest there
uniform float hill = 0.0;  // m the land has climbed at its far end, inland
uniform vec2 relief[12];  // the lie of the land: z, m (BarriAround.height)
uniform int reliefs = 0;
uniform float swell = 0.0;
uniform vec3 rock_color : source_color = vec3(0.76, 0.63, 0.47);
uniform float meadow = 0.0;  // how green the ground is
uniform float roofs = 0.3;  // how much color the roofs keep
uniform float night = 0.0;
uniform bool land = false;  // the ground itself, no instance of anything
uniform bool moving = false;
// Where the barri's name stands: its middle (xz) and half its width and
// depth, the way it faces, and how far it has come up. No house there then.
uniform vec4 clearing = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec2 clearing_faces = vec2(0.0, 1.0);
uniform float cleared = 0.0;

varying vec3 v_world;
varying vec3 v_normal;
varying vec2 v_what;
varying float v_climb;
varying float v_steep;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float climb(vec2 at) {
	float t = clamp((inside.y - at.y) / reach, 0.0, 1.0);
	float h = reliefs > 0 ? relief[0].y : 0.0;
	for (int i = 1; i < reliefs; i++) {
		vec2 a = relief[i - 1];
		h = mix(h, relief[i].y, clamp((at.y - a.x) / (relief[i].x - a.x), 0.0, 1.0));
	}
	float aside = max(inside.x - at.x, at.x - inside.z);
	return hill * t * t * (3.0 - 2.0 * t) + h * (1.0 + swell * smoothstep(0.0, 25.0, aside));
}

void vertex() {
	vec4 custom = INSTANCE_CUSTOM;
	if (moving) {
		// the street runs along the instance's own x
		float along = mod(custom.x * custom.z + TIME * custom.y, max(custom.z, 1.0));
		VERTEX.x += along / length(MODEL_MATRIX[0].xyz);
	}
	vec3 facing = NORMAL;
	if (!land && !moving && COLOR.b > 0.25) {
		bool along_x = COLOR.b < 0.75;
		float across = along_x ? VERTEX.z : VERTEX.x;
		float wide = length(MODEL_MATRIX[along_x ? 2 : 0].xyz);
		float high = length(MODEL_MATRIX[1].xyz);
		if (VERTEX.y > 0.49) {
			VERTEX.y += PITCH * wide * (0.5 - abs(across)) / high;
		}
		if (facing.y > 0.5) {
			// in the unit box's own space, as every other normal here
			float lean = 2.0 * PITCH * 0.5 * wide / high;
			facing = normalize(along_x ? vec3(0.0, 1.0, UV.y * lean) : vec3(UV.x * lean, 1.0, 0.0));
		}
	}
	vec2 at = moving ? (MODEL_MATRIX * vec4(VERTEX.x, 0.0, 0.0, 1.0)).xz : MODEL_MATRIX[3].xz;
	vec2 off = at - clearing.xy;
	vec2 side = vec2(clearing_faces.y, -clearing_faces.x);
	bool in_way = abs(dot(off, side)) < clearing.z && abs(dot(off, clearing_faces)) < clearing.w;
	if (in_way && !land) {
		VERTEX.y = mix(VERTEX.y, -0.52, cleared);
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_climb = climb(land ? v_world.xz : at);
	if (land) {
		v_climb *= 1.0 - UV.y; // the foot of the wall along the barri's edge
	}
	v_world.y += v_climb;
	VERTEX.y += v_climb / length(MODEL_MATRIX[1].xyz);
	v_normal = normalize(mat3(MODEL_MATRIX) * (facing / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz))));
	v_steep = 0.0;
	if (land) {
		vec2 slope = vec2(climb(v_world.xz + vec2(1.5, 0.0)) - climb(v_world.xz - vec2(1.5, 0.0)), climb(v_world.xz + vec2(0.0, 0.8)) - climb(v_world.xz - vec2(0.0, 0.8))) / vec2(3.0, 1.6);
		v_normal = normalize(vec3(-slope.x, 1.0, -slope.y));
		v_steep = length(slope);
		if (abs(NORMAL.y) < 0.5) {
			v_normal = NORMAL;
			v_steep = 1.0;
		}
	}
	v_what = land ? vec2(1.0, 0.0) : COLOR.rg;
}

void fragment() {
	vec2 out_by = max(max(inside.xy - v_world.xz, v_world.xz - inside.zw), vec2(0.0));
	float away = length(out_by) / reach;
	float gone = smoothstep(0.0, 0.8, away);
	float sun = max(dot(v_normal, normalize(to_sun)), 0.0);
	float up = step(0.5, v_normal.y);
	bool tree = abs(v_what.y - KIND_TREE) < 0.1;
	bool car = v_what.y > KIND_CAR - 0.1;
	vec3 body = paper;
	if (tree) {
		body = leaf_color;
	} else if (car) {
		body = v_what.y > 0.9 ? taxi_color : mix(paper, vec3(1.0), 0.6);
	} else if (v_what.y > 0.05) {
		body = vec3(0.86, 0.84, 0.8);
	} else if (v_world.y - v_climb > foot + 1.0) {
		body = mix(paper, roof_color, up * roofs);
	}
	if (land) {
		body = mix(body, leaf_color * 1.06, meadow * (1.0 - smoothstep(0.1, 0.6, away)));
		// bare rock where it falls away, in ledges
		float ledge = hash21(vec2(floor(v_world.y / 1.7), floor((v_world.x + (abs(v_normal.y) < 0.01 ? v_world.z : 0.0)) / 9.0 + 3.0 * hash21(vec2(floor(v_world.y / 1.7), 2.0)))));
		body = mix(body, rock_color * (0.86 + 0.26 * ledge), smoothstep(0.45, 0.85, v_steep));
	}
	vec3 col = body * v_what.x * mix(shade_color, sun_color, 0.15 + 0.85 * sun);
	float above = v_world.y - v_climb - foot;
	col *= mix(0.8, 1.0, smoothstep(0.0, 7.0, above + (car || tree ? 5.0 : 0.0)));
	// rows of windows, no more than a hint, gone before they shimmer
	if (!car && !tree && v_what.y < 0.05) {
		float along = abs(v_normal.x) > 0.5 ? v_world.z : v_world.x;
		vec2 cell = vec2(along / 2.6, above / 3.1);
		vec2 q = fract(cell);
		float wall = 1.0 - step(0.5, abs(v_normal.y));
		float pane = step(0.32, q.x) * step(q.x, 0.68) * step(0.3, q.y) * step(q.y, 0.78) * wall;
		pane *= 1.0 - smoothstep(0.25, 0.6, max(fwidth(cell.x), fwidth(cell.y)));
		col *= 1.0 - 0.16 * pane;
		float lit = pane * step(0.72, hash21(floor(cell))) * night;
		col = mix(col, vec3(1.0, 0.72, 0.38) * 0.7, lit * 0.8);
	}
	ALBEDO = mix(col, haze_color, 0.1 + 0.9 * gone);
	// all one haze by now, so it can thin out over whatever sky is behind it
	ALPHA = 1.0 - smoothstep(0.75, 1.0, away);
}
