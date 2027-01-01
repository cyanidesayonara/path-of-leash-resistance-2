// What years in a street leave on its ground (docs/specs/barri-style.md, Wear), the
// same on every paving, so that it runs on over their joints and edges: cleaner and
// dirtier stretches, dark patches where things stood and dripped, spills with a tail,
// specks. Mostly large and soft; the small is gone before it could shimmer.
float worn_hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float worn_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
			mix(worn_hash(i), worn_hash(i + vec2(1.0, 0.0)), u.x),
			mix(worn_hash(i + vec2(0.0, 1.0)), worn_hash(i + 1.0), u.x), u.y);
}

// `col` at `w` (world x and z, m) after as much use as `grime` says, 0 to 1.
vec3 worn(vec3 col, vec2 w, float grime) {
	float px = max(length(dFdx(w)), length(dFdy(w)));
	float rag = worn_noise(w * 1.7 + 11.0);
	float fine = worn_noise(w * 6.3 + 3.0);
	float broad = worn_noise(w * 0.13 + 4.0) * 0.65 + worn_noise(w * 0.41 + 17.0) * 0.35;
	col *= 1.0 + (broad - 0.5) * mix(0.14, 0.42, grime);

	float ground_in = broad * 0.35 + worn_noise(w * 0.52 + 31.0) * 0.4 + rag * 0.17 + fine * 0.08;
	float dark = smoothstep(0.52, 0.72, ground_in);
	col = mix(col, col * vec3(0.66, 0.62, 0.57), dark * mix(0.25, 0.85, grime));

	// one spill in some squares of 2.6 m, and where it ran
	vec2 cell = floor(w / 2.6);
	float one = worn_hash(cell + 7.1);
	vec2 q = w - (cell + 0.35 + 0.3 * vec2(worn_hash(cell + 2.3), worn_hash(cell + 5.9))) * 2.6;
	float turn = one * 77.0;
	q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
	float size = mix(0.12, 0.42, worn_hash(cell + 9.4));
	float pool = length(q) / size + (rag - 0.5) * 1.3 + (fine - 0.5) * 0.9;
	float tail = length(vec2(q.x * 8.0, q.y - clamp(q.y, 0.0, size * 1.9))) / size + q.y * 0.25 / size + (fine - 0.5) * 1.3;
	float spill = smoothstep(1.0, 0.45, min(pool, tail)) * step(one, mix(0.12, 0.5, grime));
	col = mix(col, col * vec3(0.60, 0.57, 0.54), spill * mix(0.3, 0.6, grime));

	float specks = smoothstep(0.78, 0.92, worn_noise(w * 19.0)) * (1.0 - smoothstep(0.01, 0.03, px));
	return mix(col, col * 0.78, specks * mix(0.2, 0.6, grime));
}
