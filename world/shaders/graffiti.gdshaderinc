// Years of spray paint on a wall nobody looks after (docs/specs/sant-adria.md):
// big rounded letters with an outline and a shadow, thin tags scrawled over
// and beside them, and gray squares where somebody once painted it out. All
// from hashes, the colors linear as ALBEDO takes them: no word is spelled, and there is no picture to download.

float gr_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float gr_stroke(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

vec3 gr_paint(float h) {
	if (h < 0.18) {
		return vec3(0.579, 0.612, 0.664); // chrome
	}
	if (h < 0.34) {
		return vec3(0.699, 0.029, 0.036);
	}
	if (h < 0.5) {
		return vec3(0.018, 0.148, 0.579);
	}
	if (h < 0.64) {
		return vec3(0.893, 0.485, 0.023);
	}
	if (h < 0.78) {
		return vec3(0.036, 0.349, 0.148);
	}
	return h < 0.9 ? vec3(0.755, 0.148, 0.401) : vec3(0.852, 0.832, 0.755);
}

// Distance to a made-up letter in a box 1 wide and 1.5 high about 0.
float gr_letter(vec2 p, float h) {
	p.x += p.y * (h - 0.5) * 0.35;
	float w = 0.3;
	float d = gr_stroke(p, vec2(-w, -0.55), vec2(-w, 0.55));
	if (h > 0.3) {
		d = min(d, gr_stroke(p, vec2(-w, 0.55), vec2(w, 0.5)));
	}
	if (h < 0.62) {
		d = min(d, gr_stroke(p, vec2(-w, -0.55), vec2(w, -0.5)));
	}
	if (fract(h * 7.0) > 0.4) {
		d = min(d, gr_stroke(p, vec2(-w, 0.02), vec2(w, 0.06)));
	}
	if (fract(h * 13.0) > 0.5) {
		d = min(d, gr_stroke(p, vec2(w, 0.5), vec2(w * 0.9, 0.05)));
	}
	if (fract(h * 17.0) > 0.42) {
		d = min(d, gr_stroke(p, vec2(0.0, 0.04), vec2(w, -0.52)));
	}
	return d;
}

float gr_word(vec2 p, float id, float count) {
	float d = 1e3;
	float at = floor(p.x);
	for (float k = -1.0; k <= 1.0; k += 1.0) {
		float n = at + k;
		if (n < 0.0 || n >= count) {
			continue;
		}
		float h = gr_hash(vec2(id, n * 3.7));
		vec2 q = p - vec2(n + 0.5, (fract(h * 5.0) - 0.5) * 0.22);
		d = min(d, gr_letter(q / (0.92 + 0.2 * fract(h * 11.0)), h));
	}
	return d;
}

// One layer of pieces along a wall: `p` in m, each in a slot `slot` m long.
vec4 gr_pieces(vec2 p, float slot, float tall, float base, float seed, float share, float soft) {
	float id = floor(p.x / slot) + seed * 31.0;
	float h = gr_hash(vec2(id, seed));
	if (h > share) {
		return vec4(0.0);
	}
	float unit = tall * (0.75 + 0.35 * fract(h * 23.0)) / 1.7;
	float count = floor(min(slot / unit - 0.6, 5.0));
	vec2 q = vec2(mod(p.x, slot), p.y - base - (fract(h * 9.0) - 0.3) * 0.5) / unit;
	q.x -= (slot / unit - count) * 0.5;
	q.y -= 0.85;
	float s = soft / unit;
	float d = gr_word(q, id, count);
	float shade = gr_word(q + vec2(-0.09, 0.09), id, count);
	vec3 fill = gr_paint(fract(h * 37.0));
	fill = mix(fill, gr_paint(fract(h * 53.0)), smoothstep(-0.7, 0.6, q.y) * 0.8);
	vec3 ink = vec3(0.003, 0.003, 0.006);
	float body = 1.0 - smoothstep(-s, s, d - 0.17);
	float line = 1.0 - smoothstep(-s, s, d - 0.225);
	float drop = 1.0 - smoothstep(-s, s, shade - 0.21);
	float halo = 1.0 - smoothstep(-s, s, d - 0.3);
	vec3 col = mix(gr_paint(fract(h * 71.0)), ink, max(line, drop));
	col = mix(col, fill, body);
	// a shine on the shoulder of each stroke
	col = mix(col, vec3(0.935), body * (1.0 - smoothstep(0.02, 0.02 + s, abs(shade - 0.03))) * 0.6);
	return vec4(col, max(halo, drop));
}

// A quick signature: thin letters run together, leaning, underlined.
float gr_tag(vec2 p, float slot, float seed, float soft) {
	float id = floor(p.x / slot);
	float h = gr_hash(vec2(id, seed + 5.0));
	if (h > 0.68) {
		return 0.0;
	}
	float unit = 0.26 + 0.2 * fract(h * 31.0);
	float count = 3.0 + floor(fract(h * 47.0) * 3.0);
	vec2 q = vec2(mod(p.x, slot) - slot * 0.5, p.y - 0.75 - 1.8 * fract(h * 29.0)) / unit;
	q.y -= q.x * (fract(h * 41.0) - 0.4) * 0.3;
	q.x = q.x * 1.25 + count * 0.5 - q.y * 0.35;
	float d = gr_word(q, id + seed, count);
	float under = abs(q.y + 0.95 + 0.12 * sin(q.x * 2.0));
	d = min(d, under + max(0.0, abs(q.x - count * 0.5) - count * 0.6));
	float s = soft / unit;
	return 1.0 - smoothstep(0.05, 0.05 + s, d);
}

// The wall's color with all of it on, from the ground up to about `high` m.
vec3 graffiti(vec3 wall, vec2 p, float high, float seed) {
	if (p.y > high + 1.0) {
		return wall;
	}
	float soft = max(fwidth(p.x), fwidth(p.y)) + 0.004;
	vec3 col = wall;
	// painted out, and painted over again
	vec2 cell = floor(vec2(p.x / 3.7, seed));
	float b = gr_hash(cell + 17.0);
	vec2 in_cell = vec2(mod(p.x, 3.7), p.y);
	vec2 far = abs(in_cell - vec2(1.85, 1.1 + b)) - vec2(1.0 + b, 0.7 + 0.6 * b);
	float gray = 1.0 - smoothstep(-soft, soft, max(far.x, far.y));
	col = mix(col, vec3(0.325, 0.325, 0.302) + 0.08 * (b - 0.5), gray * step(b, 0.4) * 0.85);
	vec4 one = gr_pieces(p, 7.3, high * 0.62, 0.3, seed + 1.0, 0.92, soft);
	col = mix(col, one.rgb, one.a);
	vec4 two = gr_pieces(p + vec2(3.1, 0.0), 5.1, high * 0.42, 0.15, seed + 2.0, 0.75, soft);
	col = mix(col, two.rgb, two.a);
	vec4 top = gr_pieces(p + vec2(1.7, 0.0), 11.0, high * 0.4, high * 0.6, seed + 3.0, 0.6, soft);
	col = mix(col, top.rgb, top.a);
	float thin = 1.0 - smoothstep(0.02, 0.09, soft);
	col = mix(col, vec3(0.004, 0.004, 0.008), gr_tag(p, 2.6, seed, soft) * thin);
	vec3 bright = gr_paint(gr_hash(vec2(floor(p.x / 3.4), seed + 9.0)));
	col = mix(col, bright, gr_tag(p + vec2(1.1, -0.5), 3.4, seed + 4.0, soft) * thin);
	// the damp has eaten the lowest of it, and years the rest
	float worn = 0.16 + 0.35 * (1.0 - smoothstep(0.0, 0.5, p.y));
	return mix(col, wall, worn);
}
