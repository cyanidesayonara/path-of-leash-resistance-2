shader_type spatial;
// Varnished papier-mache: torn strips of paper pasted over each other and
// painted (GegantFigure). COLOR is the paint (sRGB). The strips are laid in
// the figure's own space, so they stay put as he moves.

const float STRIP = 9.0;  // strips a meter
const float RELIEF = 0.0016;  // m

varying vec3 v_at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// x: how high the paper is here, y: which strip it is
vec2 paper(vec3 p) {
	vec2 q = vec2(atan(p.x, -p.z) * 0.33, p.y);
	q = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * q * vec2(STRIP * 0.55);
	q += 0.35 * vec2(smooth_noise(q * 3.1), smooth_noise(q * 2.7 + 9.0));
	float row = floor(q.y * 1.9);
	float col = floor(q.x + hash(vec2(row, 3.0)) * 5.0);
	vec2 f = fract(vec2(q.x + hash(vec2(row, 3.0)) * 5.0, q.y * 1.9));
	float edge = min(min(f.x, 1.0 - f.x) * 1.9, min(f.y, 1.0 - f.y));
	return vec2(smoothstep(0.0, 0.07, edge), hash(vec2(row, col)));
}

void vertex() {
	v_at = VERTEX;
}

void fragment() {
	vec2 here = paper(v_at);
	vec3 coat = COLOR.rgb * (0.975 + 0.05 * here.y);
	coat *= mix(0.93, 1.0, here.x);
	if (!OUTPUT_IS_SRGB) {
		coat = pow(max(coat, vec3(0.0)), vec3(2.2));
	}
	ALBEDO = coat;
	ROUGHNESS = mix(0.5, 0.36, here.x);
	SPECULAR = 0.5;
	// the strips' edges catch the light
	float high = here.x * RELIEF;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 slope = sign(det) * (dFdx(high) * r1 + dFdy(high) * r2);
	NORMAL = normalize(abs(det) * NORMAL - 0.7 * slope);
}
