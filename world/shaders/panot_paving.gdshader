shader_type spatial;
// Barcelona Panot de flor (docs/ART_DIRECTION.md): 20x20 cm four-petal flower
// pavement tile with mortar grooves, warm limestone variation, and normal relief.

uniform vec3 base_color : source_color = vec3(0.82, 0.77, 0.69);
uniform vec3 grout_color : source_color = vec3(0.56, 0.52, 0.47);
uniform float tile_size = 0.4; // m per panot tile (slightly chunky for diorama readability)
uniform float relief = 0.35;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Height of one panot de flor tile in local UV [0, 1]^2.
float panot_height(vec2 uv) {
	vec2 p = uv - 0.5;
	// Outer mortar seam
	float edge = max(abs(p.x), abs(p.y));
	float seam = smoothstep(0.455, 0.495, edge);
	// Diagonal cross channels
	float diag = min(abs(p.x - p.y), abs(p.x + p.y));
	float d_groove = 1.0 - smoothstep(0.015, 0.04, diag);
	// Four petals along axes + center boss
	vec2 q = abs(p);
	float petal_x = length(vec2(q.x - 0.2, q.y * 1.35));
	float petal_y = length(vec2(q.x * 1.35, q.y - 0.2));
	float petals = 1.0 - smoothstep(0.11, 0.16, min(petal_x, petal_y));
	float center = 1.0 - smoothstep(0.06, 0.1, length(p));
	float ring = 1.0 - smoothstep(0.32, 0.36, abs(length(p) - 0.36));
	float h = 0.65 + 0.28 * max(petals, center) - 0.22 * d_groove - 0.45 * seam;
	return clamp(h - 0.05 * ring, 0.0, 1.0);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tiled = v_world_pos.xz / tile_size;
	vec2 cell = floor(tiled);
	vec2 uv = fract(tiled);
	float h = panot_height(uv);
	float eps = 0.015;
	float hx = panot_height(fract(tiled + vec2(eps, 0.0))) - h;
	float hz = panot_height(fract(tiled + vec2(0.0, eps))) - h;
	float shade = (hash21(cell) - 0.5) * 0.06;
	float grain = (hash21(floor(v_world_pos.xz * 28.0)) - 0.5) * 0.03;
	vec3 stone = base_color * (1.0 + shade + grain);
	vec3 col = mix(grout_color, stone, smoothstep(0.2, 0.72, h));
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.78, h);
	SPECULAR = 0.25;
	vec3 n = normalize(vec3(-hx * relief * 12.0, 1.0, -hz * relief * 12.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
