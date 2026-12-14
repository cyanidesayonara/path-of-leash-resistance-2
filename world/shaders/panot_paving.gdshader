shader_type spatial;
// Authentic Barcelona Panot de flor (Puig i Cadafalch): square beveled stone
// tile with five overlapping raised circular rings (one central ring + four
// diagonal petal rings, zero diagonal cross), fwidth-antialiased for zero shimmer.

uniform vec3 base_color : source_color = vec3(0.76, 0.72, 0.65);
uniform vec3 ridge_color : source_color = vec3(0.87, 0.83, 0.76);
uniform vec3 groove_color : source_color = vec3(0.46, 0.43, 0.39);
uniform vec3 grout_color : source_color = vec3(0.38, 0.36, 0.33);
uniform float tile_size = 0.70; // m per panot tile
uniform float relief = 0.30;
// Wear, 0..1: stains, gum, grit in the seams, tiles replaced or cracked.
uniform float grime : hint_range(0.0, 1.0) = 0.4;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smooth bilinear value noise (no pixel-grid aliasing).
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

// Signed distance to the raised 5-ring Panot de flor ridges inside [-0.5, 0.5]^2.
// Negative = on a raised ring ridge; positive = recessed stone field or hollow.
float panot_ridge_sdf(vec2 p) {
	vec2 q = abs(p);
	float r_center = length(p);
	float ring_w = 0.044;
	// 1) Central ring (sits cleanly on top so the center hollow stays open)
	float d_center_ring = abs(r_center - 0.135) - ring_w;
	// 2) Four diagonal petal rings at (+-0.168, +-0.168)
	float r_petal = length(q - vec2(0.168, 0.168));
	float d_petal_ring = abs(r_petal - 0.162) - ring_w;
	// Clip petal rings cleanly outside the central ring's inner hollow
	float d_petal_clipped = max(d_petal_ring, 0.125 - r_center);
	return min(d_center_ring, d_petal_clipped);
}

// Continuous height [0..1] of one authentic Panot de flor tile.
float panot_height(vec2 uv, float aa) {
	vec2 p = uv - 0.5;
	float edge = max(abs(p.x), abs(p.y));
	// Crisp outer mortar seam + raised square bevel border
	float seam = smoothstep(0.474 - aa, 0.496 + aa, edge);
	float rim = smoothstep(0.435 - aa, 0.455 + aa, edge) * (1.0 - seam);
	// Raised 5-ring clover rosette with rounded ridge cross-section
	float d = panot_ridge_sdf(p);
	float ridge = 1.0 - smoothstep(-aa, aa + 0.012, d);
	// Crisp incised shadow groove hugging both sides of every ring ridge
	float groove = 1.0 - smoothstep(0.0, 0.022 + aa, abs(d));
	float h = 0.54 + 0.36 * ridge + 0.16 * rim - 0.24 * groove * (1.0 - ridge) - 0.48 * seam;
	return clamp(h, 0.0, 1.0);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tiled = v_world_pos.xz / tile_size;
	vec2 cell = floor(tiled);
	vec2 uv = fract(tiled);

	// Analytical screen-space filter width: fades fine detail cleanly to prevent shimmer.
	float fw = max(length(fwidth(tiled)), 0.001);
	float aa = clamp(fw * 0.85, 0.006, 0.10);
	float detail_fade = 1.0 - smoothstep(0.18, 0.52, fw);

	vec2 p = uv - 0.5;
	float edge = max(abs(p.x), abs(p.y));
	float seam = smoothstep(0.474 - aa, 0.496 + aa, edge) * detail_fade;
	float rim = smoothstep(0.435 - aa, 0.455 + aa, edge) * (1.0 - seam) * detail_fade;

	float d = panot_ridge_sdf(p);
	float ridge = (1.0 - smoothstep(-aa, aa + 0.012, d)) * detail_fade;
	float groove = (1.0 - smoothstep(0.0, 0.024 + aa, abs(d))) * (1.0 - ridge) * detail_fade;

	// Subtle per-tile stone variation + smooth low-frequency limestone mottling.
	float tile_var = (hash21(cell) - 0.5) * 0.065 * (0.35 + 0.65 * detail_fade);
	float mottle = (value_noise(v_world_pos.xz * 2.4) - 0.5) * 0.045 * detail_fade;
	float stone_mul = 1.0 + tile_var + mottle;

	vec3 col = base_color * stone_mul;
	col = mix(col, ridge_color * stone_mul, clamp(ridge * 0.92 + rim * 0.45, 0.0, 1.0));
	col = mix(col, groove_color * stone_mul, groove * 0.82);
	col = mix(col, grout_color, seam * 0.92);

	// Wear: a few tiles swapped for plain grey or cracked across, broad
	// stains, gum, and grit packed into the seams and grooves.
	float swap = step(0.965, hash21(cell + 11.0)) * grime;
	col = mix(col, base_color * 0.82 * (1.0 + tile_var), swap);
	vec2 cp = uv - 0.5;
	float crack_dir = hash21(cell + 2.0) * 6.28318;
	float crack = 1.0 - smoothstep(0.004, 0.012 + aa * 0.5, abs(dot(cp, vec2(cos(crack_dir), sin(crack_dir)))));
	crack *= step(0.93, hash21(cell + 5.0)) * detail_fade * grime;
	col = mix(col, grout_color * 0.8, crack);
	float stain = smoothstep(0.42, 0.85, value_noise(v_world_pos.xz * 0.3 + 4.0));
	col = mix(col, col * vec3(0.66, 0.63, 0.6), stain * 0.75 * grime);
	vec2 gum_cell = floor(v_world_pos.xz * 2.4);
	vec2 gum_p = fract(v_world_pos.xz * 2.4) - vec2(hash21(gum_cell), hash21(gum_cell + 1.3)) * 0.6 - 0.2;
	float gum = (1.0 - smoothstep(0.03, 0.045, length(gum_p))) * step(0.84, hash21(gum_cell + 7.7));
	col = mix(col, vec3(0.3, 0.29, 0.29), gum * 0.75 * grime * detail_fade);
	col = mix(col, col * 0.78, (groove + seam) * 0.45 * grime);

	// Distance-damped normal relief for crisp raking golden-hour sunlight.
	float eps = clamp(fw * 0.55, 0.008, 0.045);
	float h = panot_height(uv, aa);
	float hx = panot_height(fract(tiled + vec2(eps, 0.0)), aa) - h;
	float hz = panot_height(fract(tiled + vec2(0.0, eps)), aa) - h;
	float n_str = relief * detail_fade * detail_fade * 5.2;
	vec3 n = normalize(vec3(-hx * n_str, 1.0, -hz * n_str));

	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.82, h);
	SPECULAR = 0.16;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
