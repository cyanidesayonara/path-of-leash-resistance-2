shader_type spatial;
// Catalan facade (docs/ART_DIRECTION.md, docs/specs/barri-style.md): plaster
// walls in bays and storeys anchored to the world grid, so balcony geometry
// (FacadeDetails) lands on the same bays. The barri's style sets the bay
// rhythm, the ground floor (shopfronts or arcades, some bays behind tagged
// roll shutters) and the wear: splash dirt at the foot, rain streaks, sooty
// mottling and render flaked off to the brick.

uniform vec3 wall_color : source_color = vec3(0.86, 0.73, 0.57);
uniform vec3 plinth_color : source_color = vec3(0.66, 0.60, 0.53);
uniform vec3 shutter_color : source_color = vec3(0.24, 0.42, 0.29);
uniform vec3 iron_color : source_color = vec3(0.14, 0.16, 0.20);
uniform vec3 roof_color : source_color = vec3(0.68, 0.36, 0.26);
uniform vec3 glass_color : source_color = vec3(0.16, 0.24, 0.36);
uniform vec3 brick_color : source_color = vec3(0.58, 0.34, 0.24);
uniform vec3 metal_color : source_color = vec3(0.55, 0.57, 0.57);
uniform float floor_height = 3.2;
uniform float bay_width = 3.2;
uniform float base_y = 0.15;
// 0: shopfronts with sign bands; 1: round-arched arcades.
uniform int ground_floor = 0;
uniform float roll_shutters : hint_range(0.0, 1.0) = 0.4;
uniform float grime : hint_range(0.0, 1.0) = 0.4;
uniform float flaking : hint_range(0.0, 1.0) = 0.1;
// Painted railings, for facades with no balcony geometry in front of them.
uniform bool painted_rails = true;
uniform float evening : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_nor;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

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

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return s;
}

vec3 tag_color(float r) {
	if (r < 0.3) {
		return vec3(0.07, 0.07, 0.08);
	} else if (r < 0.55) {
		return vec3(0.93, 0.92, 0.88);
	} else if (r < 0.75) {
		return vec3(0.62, 0.16, 0.20);
	}
	return vec3(0.16, 0.42, 0.62);
}

// Corrugated roll shutter, most of them tagged: a spray-paint scribble
// (contour lines of noise) over a loose patch of fill, low enough to reach.
vec3 roll_shutter(vec2 uv, float seed, float y, inout float rough) {
	float rib = 0.82 + 0.18 * smoothstep(0.2, 0.8, abs(fract(y * 9.0) - 0.5) * 2.0);
	vec3 col = metal_color * rib * (0.9 + 0.2 * hash21(vec2(seed, 3.1)));
	rough = 0.55;
	vec2 c = uv - vec2(0.5, 0.36);
	float patch = 1.0 - smoothstep(0.8, 1.0, length(c * vec2(2.4, 4.2)));
	float n = fbm(uv * vec2(4.0, 6.5) + vec2(seed * 13.7, seed * 5.3));
	float stroke = (1.0 - smoothstep(0.012, 0.024, abs(n - 0.5))) * patch;
	float fill = smoothstep(0.5, 0.53, n) * patch * step(0.6, hash21(vec2(seed, 6.6)));
	float tagged = step(0.2, hash21(vec2(seed, 9.9)));
	vec3 ink = tag_color(hash21(vec2(seed, 4.4)));
	vec3 fill_col = tag_color(hash21(vec2(seed, 5.5)));
	col = mix(col, fill_col, fill * tagged * 0.9);
	col = mix(col, ink, stroke * tagged);
	return col;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (v_world_nor.y > 0.6) {
		// Roof: terracotta clay tiles, sun-faded and patched
		vec2 ruv = v_world_pos.xz * 1.4;
		float rib = 0.5 + 0.5 * sin(ruv.x * 6.28318);
		float tile = (hash21(floor(ruv)) - 0.5) * 0.1;
		float fade = (value_noise(v_world_pos.xz * 0.25) - 0.5) * 0.2 * (0.5 + grime);
		ALBEDO = roof_color * (0.9 + 0.12 * rib + tile + fade);
		ROUGHNESS = 0.86;
	} else {
		float along = abs(v_world_nor.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		float y = max(v_world_pos.y - base_y, 0.0);
		vec2 wall_uv = vec2(along, y);
		float bay_i = floor(along / bay_width);
		float flr_i = floor(y / floor_height);
		float bx = fract(along / bay_width);
		float fy = fract(y / floor_height);
		float plaster = (hash21(floor(wall_uv * 6.0)) - 0.5) * 0.04;
		float mottle = fbm(wall_uv * 0.35);
		vec3 wall = wall_color * (0.97 + plaster + (mottle - 0.5) * 0.18 * (0.4 + grime));
		vec3 col = wall;
		float rough = 0.9;
		vec3 emit = vec3(0.0);
		bool opening = false;

		if (flr_i < 1.0) {
			// Ground floor: stone plinth course, then an opening per bay
			col = plinth_color * (0.95 + plaster + (mottle - 0.5) * 0.15);
			float seed = bay_i + floor(v_world_nor.x * 3.0 + v_world_nor.z * 7.0) * 101.0;
			float r0 = hash21(vec2(seed, 7.0));
			vec2 ouv = vec2((bx - 0.1) / 0.8, fy / 0.78);
			bool in_open = bx > 0.1 && bx < 0.9 && fy > 0.0 && fy < 0.78;
			if (ground_floor == 1) {
				float arch = length(vec2((bx - 0.5) * 2.6, max(fy - 0.52, 0.0) * 3.6));
				in_open = bx > 0.12 && bx < 0.88 && fy < 0.80 && arch < 1.0;
				ouv = vec2((bx - 0.12) / 0.76, fy / 0.8);
			}
			if (in_open) {
				opening = true;
				if (r0 < roll_shutters) {
					col = roll_shutter(ouv, seed, y, rough);
				} else {
					float lit = 0.22 + 0.55 * evening;
					col = mix(glass_color, vec3(0.98, 0.80, 0.46), lit);
					emit = vec3(1.15, 0.76, 0.30) * evening * step(0.3, r0);
					rough = 0.22;
					// Shopfront frame and door mullion
					float frame = step(ouv.x, 0.04) + step(0.96, ouv.x) + step(0.92, ouv.y);
					float mull = step(abs(ouv.x - 0.62), 0.015);
					if (frame + mull > 0.5) {
						col = mix(shutter_color, iron_color, 0.4);
						rough = 0.6;
						emit = vec3(0.0);
					}
				}
			} else if (ground_floor == 0 && bx > 0.08 && bx < 0.92 && fy > 0.80 && fy < 0.92) {
				// Painted sign band over the shopfront
				float rs = hash21(vec2(seed, 2.2));
				vec3 sign_col = mix(shutter_color, vec3(0.72, 0.30, 0.18), step(0.55, rs));
				sign_col = mix(sign_col, vec3(0.90, 0.86, 0.76), step(0.82, rs));
				col = sign_col * (0.9 + 0.1 * value_noise(wall_uv * 3.0));
				float letters = step(0.5, value_noise(vec2(bx * 30.0, fy * 40.0 + seed)));
				float in_text = step(0.25, bx) * step(bx, 0.75) * step(0.83, fy) * step(fy, 0.89);
				col = mix(col, vec3(0.95, 0.92, 0.84), letters * in_text * 0.7);
				rough = 0.7;
			}
			if (fy > 0.94) {
				col = plinth_color * 1.1;
			}
		} else {
			// Upper floors: balcony doors with persianes
			float in_win = step(0.26, bx) * step(bx, 0.74) * step(0.14, fy) * step(fy, 0.84);
			if (in_win > 0.5) {
				opening = true;
				float rnd = hash21(vec2(bay_i, flr_i));
				float blind_cut = mix(0.35, 0.82, rnd);
				if (fy > blind_cut || abs(bx - 0.5) > 0.16) {
					float slat = 0.85 + 0.15 * sin(fy * 110.0);
					float faded = 0.85 + 0.3 * hash21(vec2(bay_i, flr_i + 0.5));
					col = shutter_color * slat * faded;
					rough = 0.72;
				} else {
					col = mix(glass_color, vec3(0.98, 0.82, 0.48), evening * step(0.45, rnd) * 0.65);
					rough = 0.2;
					if (rnd > 0.45) {
						float warmth = 0.75 + 0.45 * fract(rnd * 13.7);
						emit = vec3(1.25, 0.80, 0.32) * evening * warmth;
					}
				}
			} else {
				// Stone sill and lintel round each opening
				float frame = step(0.22, bx) * step(bx, 0.78) * step(0.10, fy) * step(fy, 0.88);
				if (frame > 0.5) {
					col = mix(wall, plinth_color * 1.15, 0.55);
				}
			}
			if (painted_rails && bx > 0.16 && bx < 0.84 && fy > 0.08 && fy < 0.36) {
				float bars = step(0.75, fract(bx * 18.0));
				float rail = step(0.32, fy) + step(fy, 0.11);
				if (bars > 0.5 || rail > 0.5) {
					col = iron_color;
					rough = 0.45;
				}
			}
			if (fy < 0.05) {
				col = mix(wall, plinth_color, 0.35) * 1.04;
			}
		}

		// Render flaked off to the brick, never across an opening
		if (!opening && flaking > 0.0) {
			float f = fbm(wall_uv * 0.55 + vec2(31.0, 7.0));
			float cut = 1.0 - flaking * 0.42;
			float hole = smoothstep(cut, cut + 0.015, f);
			float edge = smoothstep(cut - 0.03, cut, f) * (1.0 - hole);
			vec2 buv = wall_uv / vec2(0.26, 0.075);
			buv.x += 0.5 * mod(floor(buv.y), 2.0);
			vec2 bf = fract(buv);
			float mortar = step(bf.x, 0.06) + step(bf.y, 0.14);
			vec3 brick = brick_color * (0.85 + 0.3 * hash21(floor(buv)));
			brick = mix(brick, vec3(0.70, 0.66, 0.58), clamp(mortar, 0.0, 1.0));
			col = mix(col, wall * 1.08, edge * 0.8);
			col = mix(col, brick, hole);
		}

		// Wear: splash dirt at the foot, rain streaks, soot under each slab
		float splash = (1.0 - smoothstep(0.0, 1.5, y)) * (0.55 + 0.45 * value_noise(wall_uv * vec2(2.0, 6.0)));
		float streak = smoothstep(0.55, 0.9, value_noise(vec2(along * 6.5, y * 0.22)));
		streak *= 0.35 + 0.65 * mottle;
		float drip = smoothstep(0.78, 1.0, fy) * step(1.0, flr_i) * value_noise(vec2(along * 4.0, flr_i));
		float dirt = clamp(splash * 0.85 + streak * 0.8 + drip * 0.45, 0.0, 1.0) * grime;
		col = mix(col, col * vec3(0.55, 0.53, 0.50), dirt);
		rough = mix(rough, 0.95, dirt * 0.5);

		ALBEDO = col;
		ROUGHNESS = rough;
		EMISSION = emit;
	}
}
