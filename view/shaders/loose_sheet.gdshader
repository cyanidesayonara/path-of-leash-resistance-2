shader_type spatial;
render_mode cull_disabled;
// A bed sheet: in the air it ripples; `draped` it hangs over a dog, long along z,
// with folds down its sides; on the ground it lies in a few creases.

uniform vec4 color : source_color = vec4(0.95, 0.93, 0.88, 1.0);
uniform float draped = 0.0;
uniform float flying = 1.0;
const vec2 BACK = vec2(0.17, 0.42); // m, half of what lies flat on her

vec3 hung(vec2 p) {
	vec3 loose = vec3(p.x, 0.02, p.y);
	loose.y += flying * 0.16 * sin(p.x * 3.4 + TIME * 5.0) * cos(p.y * 2.7 - TIME * 3.6);
	loose.y += 0.018 * sin(p.x * 9.0 + p.y * 5.0) * sin(p.y * 7.0);
	vec2 e = p / BACK;
	float r = length(e);
	vec2 dir = e / max(r, 0.001);
	float reach = length(dir * BACK);
	float past = max(r - 1.0, 0.0) * reach;
	float fold = 0.045 * sin(atan(dir.y, dir.x) * 11.0) * smoothstep(0.05, 0.35, past);
	vec2 flat_at = dir * BACK * min(r, 1.0) + dir * (past * 0.24 + fold);
	float dome = 0.05 * (1.0 - min(r, 1.0) * min(r, 1.0));
	vec3 worn = vec3(flat_at.x, dome - min(past * 0.92, 0.57), flat_at.y);
	return mix(loose, worn, draped);
}

void vertex() {
	vec2 p = VERTEX.xz;
	vec3 at = hung(p);
	vec3 dx = hung(p + vec2(0.03, 0.0)) - at;
	vec3 dz = hung(p + vec2(0.0, 0.03)) - at;
	VERTEX = at;
	NORMAL = normalize(cross(dz, dx));
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float stripe = step(0.86, abs(UV.y * 2.0 - 1.0)) * step(abs(UV.y * 2.0 - 1.0), 0.93);
	ALBEDO = mix(color.rgb, vec3(0.35, 0.47, 0.62), stripe);
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.22);
}
