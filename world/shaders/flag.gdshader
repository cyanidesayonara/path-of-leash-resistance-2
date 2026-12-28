shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// A flag on its staff (world/flag_cloth.gd). The mesh is all at the staff: UV2 says
// how far along the cloth and which flag, and this lays it out downwind. A light sea
// breeze comes and goes, so it lifts and sinks; a gust (WindView) swings it round and
// snaps it out straight; rain makes it heavy.

global uniform vec3 gust;  // the way it blows, 0-1 long
global uniform float wet;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float span = 1.68;  // m, staff to free edge
uniform vec3 breeze = vec3(0.93, 0.0, -0.37);  // which way, on a day with no wind in it

// A point `u` of the way out along the cloth, `v` of the way down it, from the staff.
vec3 out_to(float u, float v, float id, float t) {
	float g = length(gust);
	float late = t - u * 0.7 - id * 0.35;  // the free edge hears of it last
	float air = 0.5 + 0.2 * sin(late * 0.53) + 0.14 * sin(late * 1.27 + 1.7);
	float lift = clamp(air * (1.0 - 0.45 * wet) + g * 0.9, 0.0, 1.0);
	vec3 way = breeze * (1.0 - 0.75 * g) + gust * 1.6;
	float veer = 0.16 * sin(late * 0.71 + id);
	way = normalize(vec3(way.x - way.z * veer, 0.0, way.z + way.x * veer));
	vec3 side = vec3(-way.z, 0.0, way.x);
	float sag = mix(1.32, 0.05, smoothstep(0.0, 0.95, lift));  // rad under level
	float far = u * span;
	vec3 p = way * far * cos(sag) + vec3(0.0, -far * sin(sag), 0.0);
	// waves run out from the upper corner, freer the further from the staff
	float roll = sin(u * 6.2 + v * 0.9 - t * 5.2 - id * 1.9);
	float ripple = sin(u * 12.5 - v * 1.6 - t * 9.7 - id * 2.7);
	float snap = sin(u * 17.0 + v * 2.1 - t * 21.0 - id);
	float loose = sin(u * 13.0 + v * 0.7 + id * 1.3);  // folds of a cloth hanging down
	float free = u * (0.4 + 0.6 * u);
	p += side * (roll * 0.15 * free * (0.4 + 0.6 * lift) + ripple * 0.045 * free * lift);
	p += side * (snap * 0.05 * free * g + loose * 0.1 * u * (1.0 - lift));
	p.y += (roll * 0.03 + snap * 0.02 * g) * free;
	return p;
}

void vertex() {
	float t = TIME;
	mat3 home = inverse(mat3(MODEL_MATRIX));
	vec3 here = out_to(UV2.x, UV2.y, COLOR.r * 10.0, t);
	vec3 along = out_to(UV2.x + 0.02, UV2.y, COLOR.r * 10.0, t) - here;
	vec3 down = out_to(UV2.x, UV2.y + 0.02, COLOR.r * 10.0, t) - here - vec3(0.0, 0.0224, 0.0);
	VERTEX += home * here;
	NORMAL = normalize(home * cross(down, along));
}

void fragment() {
	ALBEDO = texture(cloth, UV).rgb * 0.8 * (1.0 - 0.25 * wet);
	ROUGHNESS = mix(0.85, 0.55, wet);
	SPECULAR = 0.15;
	BACKLIGHT = ALBEDO * 0.22;
}
