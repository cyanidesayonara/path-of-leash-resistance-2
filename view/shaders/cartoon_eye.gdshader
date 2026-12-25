shader_type spatial;
// An eyeball (docs/specs/human-body.md, The face): the iris goes where
// `gaze` points, the glint stays where the light is.

uniform vec3 iris : source_color = vec3(0.42, 0.25, 0.12);
uniform vec2 gaze = vec2(0.0);  // rad: right, up
uniform float pupil = 0.27;  // rad
uniform float iris_size = 0.5;  // rad
uniform float slit = 1.0;  // over 1, a cat's: this much taller than wide
uniform vec2 glint = vec2(-0.3, 0.36);  // rad

varying vec3 v_way;

vec3 toward(vec2 a) {
	return normalize(vec3(sin(a.x) * cos(a.y), sin(a.y), -cos(a.x) * cos(a.y)));
}

void vertex() {
	v_way = VERTEX;
}

void fragment() {
	vec3 way = normalize(v_way);
	vec3 eye = toward(gaze);
	float off = acos(clamp(dot(way, eye), -1.0, 1.0));
	float px = max(fwidth(off), 0.001);
	vec3 col = vec3(0.95, 0.92, 0.86) * (1.0 - 0.18 * smoothstep(0.2, 1.1, way.y));
	// darker at the rim and the top, lit from below, as a wet eye is
	float r = off / iris_size;
	vec3 tone = iris * mix(0.75, 1.75, smoothstep(0.3, -0.45, way.y - eye.y));
	tone *= 1.0 - 0.6 * smoothstep(0.72, 1.0, r);
	col = mix(col, tone, 1.0 - smoothstep(iris_size - px, iris_size + px, off));
	float hole = off;
	if (slit > 1.0) {
		vec3 right = normalize(cross(eye, vec3(0.0, 1.0, 0.0)));
		hole = length(vec2(dot(way, right) * slit, dot(way, cross(right, eye)))) + step(dot(way, eye), 0.0) * 9.0;
	}
	float soft = px * slit;
	col = mix(col, vec3(0.012), 1.0 - smoothstep(pupil - soft, pupil + soft, hole));
	float spark = acos(clamp(dot(way, toward(gaze * 0.6 + glint)), -1.0, 1.0));
	float small = acos(clamp(dot(way, toward(gaze * 0.6 - glint * 0.75)), -1.0, 1.0));
	float shine = 1.0 - smoothstep(0.13 - px, 0.13 + px, spark);
	shine = max(shine, 0.7 * (1.0 - smoothstep(0.065 - px, 0.065 + px, small)));
	ALBEDO = mix(col, vec3(1.0), shine);
	EMISSION = vec3(0.35) * shine;
	ROUGHNESS = 0.12;
}
