shader_type spatial;
render_mode diffuse_lambert_wrap;
// The human's skin with a mouth drawn on it (docs/specs/human-body.md, The
// face): where on the head decides, so it lies on the cheeks at any angle
// and moves through any shape between two. COLOR darkens the hollows.

uniform vec3 skin : source_color = vec3(0.9, 0.66, 0.51);
uniform vec3 ink : source_color = vec3(0.2, 0.08, 0.07);
uniform vec3 tongue : source_color = vec3(0.82, 0.33, 0.32);
uniform vec3 teeth : source_color = vec3(0.98, 0.95, 0.88);
uniform vec2 at = vec2(0.0, 0.092);  // m, the mouth's middle
uniform float smile = 0.1;  // -1 down to 1 up
uniform float open = 0.0;  // 0-1
uniform float wide = 1.0;
uniform float skew = 0.0;  // one corner higher than the other
uniform float grit = 0.0;  // 1 shows clenched teeth

varying vec3 v_at;

void vertex() {
	v_at = VERTEX;
}

float inside(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

void fragment() {
	vec3 col = skin * COLOR.rgb;
	// warm cheeks, a warm nose and warm ears
	vec3 cheek = (vec3(abs(v_at.x), v_at.yz) - vec3(0.098, 0.125, -0.13)) / 0.036;
	vec3 tip = (v_at - vec3(0.0, 0.15, -0.21)) / 0.034;
	float warm = max(max(exp(-dot(cheek, cheek)), 0.8 * exp(-dot(tip, tip))), 0.6 * smoothstep(0.165, 0.185, abs(v_at.x)));
	col *= 1.0 - warm * vec3(0.0, 0.17, 0.15);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	RIM = 0.25;
	RIM_TINT = 0.7;
	float px = max(length(vec2(dFdx(v_at.x), dFdy(v_at.x))), 1e-5) * 0.8;
	if (v_at.z < -0.06) {
		vec2 q = v_at.xy - at;
		float half_w = 0.047 * wide;
		float x = q.x / half_w;
		float arch = max(1.0 - x * x, 0.0);
		float mid = smile * 0.02 * (x * x - 0.45) + skew * 0.008 * x;
		float top = mid + open * 0.008 * sqrt(arch) + 0.0022 * sqrt(arch);
		float low = mid - open * 0.05 * sqrt(arch) - 0.0022 * sqrt(arch);
		float gap = max(max(q.y - top, low - q.y), abs(q.x) - half_w);
		float lip = max(max(q.y - top - 0.0022, low - 0.0022 - q.y), abs(q.x) - half_w - 0.0015);
		col = mix(col, ink * 1.35, inside(lip, px) * 0.85);
		vec3 deep = ink * 0.55;
		float t_top = top - 0.0105 - 0.006 * grit;
		deep = mix(deep, tongue, inside(length(vec2(x * 0.75, (q.y - low) / max(open * 0.026, 0.001))) - 1.0, px * 40.0));
		float shown = smoothstep(0.12, 0.3, open);
		deep = mix(deep, teeth, inside(t_top - q.y, px) * shown);
		if (grit > 0.0) {
			float line = min(abs(fract(q.x / 0.0125 + 0.5) - 0.5) * 0.0125, abs(q.y - (top + low) * 0.5));
			deep = mix(deep, mix(teeth, ink, inside(line - 0.0006, px) * 0.6), grit);
		}
		col = mix(col, deep, inside(gap, px));
		// a soft crease where a smile pushes into the cheek
		vec2 c = vec2(abs(q.x) - half_w - 0.002, q.y - smile * 0.011);
		float dent = exp(-dot(c, c) / 0.00004) * 0.28 * abs(smile);
		// and a shade under the lip
		vec2 u = vec2(q.x / 0.026, (q.y - low + 0.011) / 0.005);
		col *= 1.0 - max(dent, exp(-dot(u, u)) * 0.16);
	}
	ALBEDO = col;
}
