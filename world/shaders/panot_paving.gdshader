shader_type spatial;
// Barcelona Panot de flor (docs/ART_DIRECTION.md): four-petal almond-blossom
// pavement tile with crisp carved flower etching, mortar seams, warm limestone
// variation, and fwidth-antialiased relief so tiles never shimmer in motion.

uniform vec3 base_color : source_color = vec3(0.83, 0.78, 0.70);
uniform vec3 petal_color : source_color = vec3(0.88, 0.83, 0.75);
uniform vec3 etch_color : source_color = vec3(0.56, 0.52, 0.47);
uniform vec3 grout_color : source_color = vec3(0.45, 0.42, 0.38);
uniform float tile_size = 0.72; // m per panot tile (readable at diorama camera height)
uniform float relief = 0.32;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth bilinear value noise (no hard pixel grid, zero shimmer).
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Signed distance to the raised four-petal Panot de flor relief inside local UV [0, 1]^2.
// Negative = inside raised flower/center; positive = carved recess around the flower.
float panot_flower_sdf(vec2 p) {
	vec2 q = abs(p);
	// Four plump teardrop petals along +x, -x, +y, -y
	float px = length(vec2((q.x - 0.215) * 0.92, q.y * 1.48)) - 0.135;
	float py = length(vec2(q.x * 1.48, (q.y - 0.215) * 0.92)) - 0.135;
	float petals = min(px, py);
	// Raised central button
	float center = length(p) - 0.088;
	return min(petals, center);
}

// Continuous height [0..1] of one Panot de flor tile with antialias width `aa`.
float panot_height(vec2 uv, float aa) {
	vec2 p = uv - 0.5;
	float edge = max(abs(p.x), abs(p.y));
	// Outer mortar seam
	float seam = smoothstep(0.465 - aa, 0.495 + aa, edge);
	// Recessed circular medallion holding the flower
	float r = length(p);
	float medallion = 1.0 - smoothstep(0.385 - aa, 0.415 + aa, r);
	// Raised four-petal flower + center boss inside the medallion
	float flower_d = panot_flower_sdf(p);
	float flower = 1.0 - smoothstep(-aa, aa + 0.025, flower_d);
	// Crisp carved outline groove right around the petals and center
	float center_ring = 1.0 - smoothstep(0.0, 0.022 + aa, abs(length(p) - 0.095));
	// Diagonal corner channels from medallion edge to tile corners
	float diag = min(abs(p.x - p.y), abs(p.x + p.y));
	float corner_groove = (1.0 - smoothstep(0.014, 0.032 + aa, diag)) * (1.0 - medallion);

	float h = 0.72;
	h -= 0.44 * medallion * (1.0 - flower);
	h += 0.22 * medallion * flower;
	h -= 0.16 * center_ring;
	h -= 0.16 * corner_groove;
	h -= 0.58 * seam;
	return clamp(h, 0.0, 1.0);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tiled = v_world_pos.xz / tile_size;
	vec2 cell = floor(tiled);
	vec2 uv = fract(tiled);

	// Analytical screen-space filter width: fades sub-pixel detail cleanly to avoid shimmer.
	float fw = max(length(fwidth(tiled)), 0.001);
	float aa = clamp(fw * 0.9, 0.008, 0.12);
	float detail_fade = 1.0 - smoothstep(0.18, 0.52, fw);

	vec2 p = uv - 0.5;
	float edge = max(abs(p.x), abs(p.y));
	float seam = smoothstep(0.465 - aa, 0.495 + aa, edge) * detail_fade;
	float medallion = (1.0 - smoothstep(0.385 - aa, 0.415 + aa, length(p))) * detail_fade;
	float flower = 1.0 - smoothstep(-aa, aa + 0.025, panot_flower_sdf(p));
	float recess = medallion * (1.0 - flower);
	float raised_flower = medallion * flower;
	float center_ring = (1.0 - smoothstep(0.0, 0.022 + aa, abs(length(p) - 0.095))) * detail_fade;
	float diag = min(abs(p.x - p.y), abs(p.x + p.y));
	float corner_groove = (1.0 - smoothstep(0.014, 0.032 + aa, diag)) * (1.0 - medallion) * detail_fade;

	// Per-tile limestone tint + smooth low-frequency stone mottling (no pixel-grid noise).
	float tile_var = (hash21(cell) - 0.5) * 0.075 * (0.35 + 0.65 * detail_fade);
	float mottle = (value_noise(v_world_pos.xz * 2.2) - 0.5) * 0.04 * detail_fade;
	float stone_mul = 1.0 + tile_var + mottle;

	vec3 col = base_color * stone_mul;
	col = mix(col, petal_color * stone_mul, raised_flower * 0.85);
	col = mix(col, etch_color * stone_mul, clamp(recess * 0.82 + center_ring * 0.55 + corner_groove * 0.45, 0.0, 1.0));
	col = mix(col, grout_color, seam * 0.92);

	// Distance-damped normal relief from the continuous height function.
	float eps = clamp(fw * 0.55, 0.01, 0.05);
	float h = panot_height(uv, aa);
	float hx = panot_height(fract(tiled + vec2(eps, 0.0)), aa) - h;
	float hz = panot_height(fract(tiled + vec2(0.0, eps)), aa) - h;
	float n_str = relief * detail_fade * detail_fade * 5.5;
	vec3 n = normalize(vec3(-hx * n_str, 1.0, -hz * n_str));

	ALBEDO = col;
	ROUGHNESS = mix(0.94, 0.80, h);
	SPECULAR = 0.18;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
