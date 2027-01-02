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
// A row of houses in one mesh (world/house_mesh.gd): UV is the house's number
// and the height over its foot, UV2 its colours and which part this is.
uniform bool row = false;
uniform vec3 walls[12] : source_color;
uniform vec3 shutters[8] : source_color;
// The shops' names (tools/shop_signs.py): two columns, eight names to a trade.
uniform sampler2D shop_signs : filter_linear_mipmap, repeat_disable, hint_default_black;
const vec2 SIGN_CELLS = vec2(2.0, 24.0);
const vec2 SIGN_PX = vec2(384.0, 64.0);
const float SIGN_NAMES = 8.0;
// Street art (WallArt): small things to tag a doorway with, then pieces.
uniform float street_art : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D street_art_sheet : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
const vec2 ART_CELLS = vec2(6.0, 6.0);
const float ART_PX = 384.0;
const float ART_TAGS = 8.0;
const float LOST = 0.4; // HouseMesh.LOST
const float LEAST_SHOP = 0.45; // of a bay: in less than that there is only wall
const int FRONT = 0;
const int BLANK = 1;
const int TERRACE = 2;
const int TILES = 3;
const int DARK = 4;
const int CLOTH = 6;
const int SIGN = 7;
const int TOWER = 8;
const int DOME = 9;
const int GREEN = 10;
const int GLAZED = 11;
const int CERAMIC = 12;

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

// Picture `n` of the street art (WallArt) at `u`, 0-1 over a place `wide`
// metres wide and half as high, `px` metres to a pixel. Weathered.
vec4 sprayed(vec2 u, float n, float px, float wide) {
	if (min(u.x, u.y) < 0.0 || max(u.x, u.y) > 1.0) {
		return vec4(0.0);
	}
	vec2 cell = vec2(mod(n, ART_CELLS.x), floor(n / ART_CELLS.x));
	vec2 at = clamp(vec2(u.x, 1.0 - u.y), vec2(0.01), vec2(0.99));
	float blur = max(log2(px * ART_PX / wide * 0.5), 0.0);
	vec4 art = textureLod(street_art_sheet, (cell + at) / ART_CELLS, blur);
	// a tag is written thin: worn as much as a piece is, it loses letters
	float worn = n < ART_TAGS ? 0.3 : 0.8;
	art.a *= 1.0 - worn * smoothstep(0.72, 0.8, value_noise(u * vec2(9.0, 5.0) + n * 3.7));
	return art;
}

// Corrugated roll shutter `size` metres, sprayed on where a barri has street
// art, low enough to reach. `flip`: the wall runs from right to left. One in
// three is painted; each has an age of its own, more in a grimy barri, which
// rusts it at its foot and under its box, streaks it and scuffs it.
vec3 roll_shutter(vec2 uv, vec2 size, float px, float seed, float y, bool flip, inout float rough) {
	float rib = 0.82 + 0.18 * smoothstep(0.2, 0.8, abs(fract(y * 9.0) - 0.5) * 2.0);
	float coat = hash21(vec2(seed, 5.7));
	vec3 col = metal_color;
	if (coat < 0.33) {
		col = coat < 0.13 ? shutter_color * 0.8 + 0.07
				: (coat < 0.23 ? vec3(0.45, 0.30, 0.22) : vec3(0.72, 0.68, 0.58));
	}
	col *= 0.9 + 0.2 * hash21(vec2(seed, 3.1));
	rough = 0.55;
	float near = clamp(1.3 - px / 0.06, 0.0, 1.0);
	float age = clamp(grime * (0.3 + 1.5 * hash21(vec2(seed, 6.2))), 0.0, 1.0);
	float x = uv.x * size.x + seed * 3.7;
	float up = uv.y * size.y;
	float ends = smoothstep(0.55, 0.0, up) + 0.6 * smoothstep(0.35, 0.0, size.y - up);
	float patchy = value_noise(vec2(x * 4.0, y * 3.0)) * 0.5 + value_noise(vec2(x * 19.0, y * 9.0)) * 0.5;
	float rust = smoothstep(0.0, 0.3, patchy + ends * 0.5 - (1.15 - age * 0.5)) * near;
	float streak = smoothstep(0.55, 0.9, value_noise(vec2(x * 15.0, y * 0.4))) * smoothstep(0.1, 1.0, uv.y);
	col = mix(col, col * vec3(0.66, 0.52, 0.42), age * streak * near);
	col = mix(col, vec3(0.42, 0.24, 0.14), rust * 0.75);
	rough = mix(rough, 0.95, max(rust, age * 0.5));
	if (hash21(vec2(seed, 9.9)) < street_art * 1.15) {
		float wide = size.x * 0.96;
		vec2 at = vec2((uv.x - 0.5) * size.x / wide + 0.5, (uv.y * size.y - 0.35) / (wide * 0.5));
		at.x = flip ? 1.0 - at.x : at.x;
		vec4 art = sprayed(at, ART_TAGS + floor(hash21(vec2(seed, 4.4)) * 27.99), px, wide);
		col = mix(col, art.rgb * 0.86, art.a);
	}
	// feet, dogs and what the street throws up; and the lock at the foot
	col = mix(col, vec3(0.20, 0.18, 0.16), smoothstep(0.5, 0.0, up) * (0.25 + 0.5 * age) * patchy * near);
	vec2 lock = abs(vec2((uv.x - 0.5) * size.x, up - 0.13));
	return lock.x < 0.09 && lock.y < 0.05 ? vec3(0.13) : col * rib;
}

// What a shop sells, by its number: its window and its name say the same.
int trade_of(float seed) {
	return int(hash21(vec2(seed, 1.9)) * 5.99);
}

// The letters of a shop's name at `u` (0-1 over its sign, as it is read),
// `px` metres to a pixel on a sign `wide` metres wide.
float shop_name(vec2 u, float seed, float px, float wide) {
	float n = float(trade_of(seed)) * SIGN_NAMES + floor(hash21(vec2(seed, 8.3)) * (SIGN_NAMES - 0.01));
	vec2 cell = vec2(mod(n, SIGN_CELLS.x), floor(n / SIGN_CELLS.x));
	vec2 at = clamp(vec2(u.x, 1.0 - u.y), vec2(0.01), vec2(0.99));
	float blur = max(log2(px * SIGN_PX.x / wide * 0.6), 0.0);
	return textureLod(shop_signs, (cell + at) / SIGN_CELLS, blur).r;
}

// Muted bright paints for goods, books and clothes.
vec3 goods_color(float r) {
	vec3 c = 0.5 + 0.5 * cos(6.28318 * (r + vec3(0.0, 0.36, 0.62)));
	return mix(vec3(dot(c, vec3(0.33))), c, 0.7) * 0.82;
}

// A shop's window and its glass door, by the shop's number: a greengrocer's
// crates, books, a baker's shelves, clothes on stands, a bar, or plants.
// `u` is 0-1 over the opening, `size` its metres, `px` the metres of a pixel.
vec3 shop_window(vec2 u, vec2 size, float px, float seed, vec3 paint, inout float rough) {
	vec2 m = u * size;
	float near = clamp(1.3 - px / 0.1, 0.0, 1.0);
	float left = size.x * 0.62;
	int kind = trade_of(seed);
	vec3 col = mix(vec3(0.20, 0.17, 0.15), vec3(0.46, 0.36, 0.24), smoothstep(0.1, 0.95, u.y));
	rough = 0.25;
	vec3 frame_col = mix(paint, iron_color, 0.25);
	if (m.x > left) {
		// The door: a painted panel, glass over it, a handle and a card
		vec2 d = vec2(m.x - left, m.y);
		float wide = size.x - left;
		if (d.x < 0.09 || d.x > wide - 0.08 || d.y < 0.55 || u.y > 0.9) {
			rough = 0.6;
			float panel = step(0.18, d.x) * step(d.x, wide - 0.17) * step(0.1, d.y) * step(d.y, 0.44);
			return frame_col * (d.y < 0.55 ? 1.0 - 0.18 * panel : 1.0);
		}
		if (abs(d.x - 0.15) < 0.018 && abs(d.y - 1.05) < 0.16) {
			return vec3(0.80, 0.68, 0.40);
		}
		if (abs(d.x - wide * 0.5) < 0.13 && abs(d.y - 1.5) < 0.08) {
			return vec3(0.93, 0.90, 0.82);
		}
		return col * 0.75;
	}
	if (m.y < 0.42) {
		rough = 0.7;
		return frame_col * (m.y < 0.06 ? 0.7 : 1.0); // under the window
	}
	if (m.x < 0.07 || m.x > left - 0.07 || u.y > 0.92 || m.y < 0.48) {
		rough = 0.6;
		return frame_col * 1.12;
	}
	vec2 w = vec2(m.x - 0.07, m.y - 0.48);
	float tall = size.y * 0.92 - 0.48;
	vec3 mean = col;
	if (kind == 0) {
		// Three tiers of crates
		float tier = floor(w.y / 0.36);
		if (tier < 3.0) {
			vec2 c = vec2(w.x / 0.42, tier);
			vec3 fruit = goods_color(hash21(floor(c) + seed));
			vec2 f = fract(w / 0.105 + vec2(0.5 * mod(floor(w.y / 0.105), 2.0), 0.0)) - 0.5;
			float round_one = 1.0 - smoothstep(0.40, 0.48, length(f));
			vec3 wood = vec3(0.62, 0.45, 0.28);
			float crate = max(step(fract(w.y / 0.36), 0.24), step(fract(c.x), 0.06));
			mean = mix(fruit, wood, 0.3) * 0.9;
			vec3 lit = fruit * (0.85 + 0.35 * (0.5 - f.x + f.y));
			col = mix(mix(fruit * 0.45, lit, round_one), wood, crate);
		}
	} else if (kind == 1) {
		// Books, spine by spine
		float shelf = fract(w.y / 0.40);
		float at = w.x / 0.05;
		float r = hash21(vec2(floor(at), floor(w.y / 0.40) + seed));
		vec3 book = goods_color(r * 1.7) * (0.8 + 0.3 * step(0.12, fract(at)));
		mean = vec3(0.45, 0.38, 0.32);
		col = shelf < 0.09 ? vec3(0.42, 0.29, 0.18) : (shelf < 0.62 + 0.28 * r ? book : col * 0.7);
	} else if (kind == 2) {
		// Loaves and rounds
		float shelf = fract(w.y / 0.46);
		vec2 f = vec2(fract(w.x / 0.27 + 0.4 * floor(w.y / 0.46)) - 0.5, (shelf - 0.30) / 0.62);
		float loaf = 1.0 - smoothstep(0.40, 0.46, length(f * vec2(1.0, 1.1)));
		vec3 crust = mix(vec3(0.80, 0.54, 0.26), vec3(0.62, 0.36, 0.16), hash21(floor(w / vec2(0.27, 0.46)) + seed));
		col = mix(vec3(0.66, 0.52, 0.36), crust * (1.0 + 0.4 * f.y), loaf);
		col = shelf < 0.08 ? vec3(0.90, 0.86, 0.76) : col;
		mean = vec3(0.72, 0.54, 0.32);
	} else if (kind == 3) {
		// Clothes on stands
		col = mix(vec3(0.82, 0.77, 0.69), vec3(0.70, 0.64, 0.56), u.y);
		vec2 f = vec2((fract(w.x / 0.62) - 0.5) * 0.62, w.y);
		float who = floor(w.x / 0.62);
		vec3 cloth = goods_color(hash21(vec2(who, seed + 4.0)));
		float flare = 0.13 + 0.10 * smoothstep(0.95, 0.35, f.y);
		if (f.y > 0.35 && f.y < 1.30 && abs(f.x) < flare) {
			col = cloth * (1.0 - 0.9 * abs(f.x));
		} else if (abs(f.x) < 0.015 && f.y < 0.4) {
			col = vec3(0.25);
		} else if (length(f - vec2(0.0, 1.43)) < 0.09) {
			col = vec3(0.90, 0.86, 0.80);
		}
		mean = mix(vec3(0.76, 0.70, 0.62), cloth, 0.35);
	} else if (kind == 4) {
		// A bar: bottles on two shelves, lamps over the counter
		float shelf = fract((w.y - 0.55) / 0.42);
		vec2 b = vec2(fract(w.x / 0.11) - 0.5, shelf);
		vec3 bottle = mix(vec3(0.20, 0.38, 0.22), goods_color(hash21(vec2(floor(w.x / 0.11), seed))), 0.4);
		if (w.y < 0.55) {
			col = vec3(0.36, 0.22, 0.14) * (0.9 + 0.2 * step(0.5, fract(w.x / 0.3)));
		} else if (w.y < 1.39) {
			float neck = b.y < 0.55 ? 0.30 : 0.11;
			col = b.y < 0.07 ? vec3(0.55, 0.38, 0.22) : (abs(b.x) < neck && b.y < 0.82 ? bottle : col);
		}
		float bulb = length(vec2((fract(w.x / 0.7) - 0.5) * 0.7, w.y - tall + 0.22));
		col = mix(col, vec3(1.0, 0.86, 0.55), 1.0 - smoothstep(0.06, 0.12, bulb));
		mean = vec3(0.40, 0.31, 0.21);
	} else {
		// Plants
		float hedge = 0.55 + 0.55 * value_noise(vec2(w.x * 3.5 + seed, seed));
		vec3 leaf = mix(vec3(0.20, 0.36, 0.18), vec3(0.45, 0.60, 0.28), value_noise(w * 14.0 + seed));
		float bloom = step(0.80, value_noise(w * 11.0 + seed * 2.0));
		col = w.y < hedge ? mix(leaf, goods_color(hash21(floor(w * 5.0))), bloom) : vec3(0.70, 0.70, 0.62);
		col = w.y < 0.2 ? vec3(0.71, 0.39, 0.24) * (0.85 + 0.2 * step(0.12, fract(w.x / 0.3))) : col;
		mean = vec3(0.42, 0.47, 0.32);
	}
	return mix(mean, col, near);
}

// Laid brick: x is the brick's own shade, y the joint. Fades to its mean as
// the courses get smaller than a pixel.
vec2 laid(vec2 uv, vec2 size, float px) {
	vec2 b = uv / size;
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 f = fract(b);
	float near = clamp(1.4 - px / size.y * 2.2, 0.0, 1.0);
	float joint = clamp(step(f.x, 0.05) + step(f.y, 0.16), 0.0, 1.0);
	return vec2(mix(0.5, hash21(floor(b)), near), mix(0.18, joint, near));
}

// What is seen in a window: a dark room, now and then behind a net curtain or a
// drawn one, with the sky in the upper part of the glass. `u` is 0-1 over it.
vec3 window_glass(vec2 u, float seed, float lit) {
	float r = hash21(vec2(seed, 4.7));
	vec3 room = mix(vec3(0.055, 0.06, 0.07), glass_color * 0.62, 0.45);
	float fold = 0.5 + 0.5 * sin(u.x * 42.0 + 3.0 * sin(u.x * 9.0 + seed));
	vec3 net = mix(vec3(0.60, 0.59, 0.55), vec3(0.76, 0.74, 0.69), fold);
	float side = abs(u.x - 0.5) * 2.0;
	float drawn = r < 0.34 ? 0.72 : (r < 0.62 ? step(0.46 + 0.06 * u.y, side) * 0.8 : 0.0);
	vec3 col = mix(room, net * 0.62, drawn);
	float sky = smoothstep(0.25, 1.0, u.y + 0.35 * (u.x - 0.5)) * (0.16 + 0.3 * hash21(vec2(seed, 8.8)));
	col = mix(col, vec3(0.47, 0.57, 0.64), sky * (1.0 - evening));
	return mix(col, vec3(0.98, 0.82, 0.48) * (0.8 + 0.3 * drawn), lit);
}

// A glazed opening with its blind: returns true inside it.
bool pane(vec2 q, vec4 box, float cut, vec3 blind, float seed, float lit, inout vec3 col, inout float rough) {
	if (q.x < box.x || q.x > box.z || q.y < box.y || q.y > box.w) {
		return false;
	}
	vec2 u = (q - box.xy) / (box.zw - box.xy);
	float rail = 0.028 / max((box.w - box.y) * floor_height, 0.1);
	float frame = step(u.x, 0.05) + step(0.95, u.x) + step(abs(u.x - 0.5), 0.025)
			+ step(u.y, rail) + step(abs(u.y - 0.74), rail * 0.6);
	if (u.y > cut) {
		col = blind * (0.86 + 0.14 * sin(q.y * 150.0));
		rough = 0.7;
	} else if (frame > 0.5) {
		col = vec3(0.80, 0.80, 0.77);
		rough = 0.5;
	} else {
		col = window_glass(u, seed, lit);
		rough = 0.2;
	}
	return true;
}

// The blocks of the sixties: brick or render between concrete slabs, a door
// and a wide window to each bay, roller blinds at every height.
bool flats(vec2 q, vec2 uv, float px, float house, vec2 id, float lit, vec3 wall, vec3 shut, inout vec3 col, inout float rough) {
	if (hash21(vec2(house, 5.7)) < 0.62) {
		vec2 b = laid(uv, vec2(0.30, 0.10), px);
		col = mix(wall * (0.84 + 0.28 * b.x), vec3(0.74, 0.69, 0.61), b.y * 0.75);
	} else {
		col = wall;
	}
	if (q.y < 0.10) {
		col = vec3(0.80, 0.77, 0.71);
	}
	float r = hash21(id + house);
	float cut = 1.0 - floor(r * 5.0) * 0.22;
	vec3 blind = mix(vec3(0.88, 0.84, 0.74), shut, step(0.6, hash21(vec2(house, 2.9))));
	if (q.x > 0.10 && q.x < 0.90 && q.y > 0.80 && q.y < 0.90) {
		col = vec3(0.80, 0.77, 0.71) * 0.94; // the lintel and the blind's box
	}
	bool door = pane(q, vec4(0.14, 0.11, 0.44, 0.80), cut, blind, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
	bool wide = pane(q, vec4(0.44, 0.38, 0.86, 0.80), cut, blind, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
	return door || wide;
}

// Quarts de casa: one tall thin window a bay, a painted band round it,
// louvred shutters folded back.
bool quarts(vec2 q, float house, vec2 id, float lit, vec3 wall, vec3 shut, inout vec3 col, inout float rough) {
	vec3 band = mix(vec3(0.93, 0.91, 0.85), shut, step(0.7, hash21(vec2(house, 8.1))) * 0.6);
	if (q.x > 0.25 && q.x < 0.75 && q.y > 0.06 && q.y < 0.90) {
		col = band;
	}
	if (abs(q.x - 0.5) > 0.19 && abs(q.x - 0.5) < 0.36 && q.y > 0.12 && q.y < 0.84) {
		col = shut * (0.84 + 0.16 * sin(q.y * 120.0));
		rough = 0.7;
		return true;
	}
	float cut = hash21(id + house) < 0.4 ? 0.0 : 1.1;
	return pane(q, vec4(0.31, 0.10, 0.69, 0.84), cut, shut, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
}

// Old stone: uneven ashlar, small deep windows under heavy lintels, now and
// then a pair of pointed arches.
bool stone(vec2 q, vec2 uv, float px, float house, vec2 id, float lit, vec3 wall, vec3 shut, inout vec3 col, inout float rough) {
	float h = hash21(vec2(house, 1.9));
	if (h < 0.7) {
		vec2 b = laid(uv, vec2(0.85, 0.42), px);
		col = mix(wall * (0.80 + 0.36 * b.x), wall * 0.55, b.y * 0.7);
	}
	float r = hash21(id + house * 3.0);
	if (r < 0.22) {
		return false; // a bay left blind
	}
	if (q.x > 0.24 && q.x < 0.76 && q.y > 0.18 && q.y < 0.84) {
		col = wall * 1.16;
	}
	if (h < 0.3 && id.y < 2.0) {
		vec2 a = vec2(fract((q.x - 0.24) / 0.26) - 0.5, q.y);
		if (q.x < 0.24 || q.x > 0.76 || a.y < 0.24 || abs(a.x) > 0.36) {
			return false;
		}
		if (a.y > 0.58 && length(vec2(abs(a.x) + 0.30, (a.y - 0.58) * 2.6)) > 0.66) {
			return false;
		}
		col = mix(glass_color * 0.8, vec3(0.98, 0.80, 0.45), lit);
		rough = 0.3;
		return true;
	}
	return pane(q, vec4(0.32, 0.24, 0.68, 0.76), r < 0.6 ? 0.45 : 1.1, shut, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
}

// The exhibition's palaces: a round arch to a bay, columns between, a band of
// small square lights above.
bool palace(vec2 q, float lit, vec3 wall, inout vec3 col, inout float rough) {
	float shaft = abs(q.x - 0.5);
	if (shaft > 0.41) {
		col = wall * (1.10 + 0.05 * sin(q.x * 130.0));
		if (q.y > 0.90 || q.y < 0.07) {
			col = wall * 1.18;
		}
		return false;
	}
	float arch = q.y < 0.56 ? shaft : length(vec2(shaft, (q.y - 0.56) * 0.82));
	if (arch < 0.33 && q.y > 0.10) {
		if (arch > 0.27 || q.y < 0.14) {
			col = wall * 1.16;
			return false;
		}
		float bar = step(shaft, 0.012) + step(abs(q.y - 0.56), 0.012);
		col = bar > 0.5 ? wall * 0.5 : mix(glass_color, vec3(0.98, 0.82, 0.48), lit);
		rough = 0.25;
		return true;
	}
	return false;
}

// Landmarks are drawn from the ground up, not storey by storey: q.y is metres.

// How tall each row of windows is in a wall `high` m tall: as many whole rows as
// fit at `least` m each, so the eaves cut none off. 0 m tall: nobody said.
float tier_of(float high, float least, float usual) {
	return high > 0.0 ? high / max(floor(high / least), 1.0) : usual;
}

// A church: dressed stone, buttresses, a tall lancet of coloured glass to a
// bay in tiers, a portal every fourth.
bool church(vec2 q, vec2 uv, float px, float bay, float high, float lit, vec3 wall, inout vec3 col, inout float rough) {
	vec2 b = laid(uv, vec2(1.1, 0.5), px);
	col = mix(wall * (0.90 + 0.18 * b.x), wall * 0.72, b.y * 0.5);
	if (q.x < 0.10 || q.x > 0.90) {
		col = wall * 1.10;
		return false;
	}
	float x = abs(q.x - 0.5) * bay_width;
	bool door = q.y < 5.0 && mod(bay, 4.0) < 1.0;
	float tier = tier_of(high, 8.2, 9.6);
	float t = door ? q.y : mod(q.y, tier) - 3.0;
	float wide = door ? 1.25 : 0.62;
	float spring = door ? 2.4 : min(tier - 5.2, 9.0);
	if (t < 0.0) {
		return false;
	}
	// two arcs that meet in a point
	float edge = t < spring ? x : length(vec2(x + wide, t - spring)) - wide;
	if (edge > wide + 0.22) {
		return false;
	}
	if (edge > wide) {
		col = wall * 1.20;
		return false;
	}
	if (door) {
		col = vec3(0.30, 0.19, 0.12) * (0.85 + 0.15 * step(0.12, fract(x * 3.0)));
		rough = 0.7;
		return true;
	}
	vec2 g = floor(vec2(x * 3.6, t * 2.4));
	float h = hash21(g + bay);
	vec3 glass = h < 0.34 ? vec3(0.13, 0.26, 0.45) : (h < 0.67 ? vec3(0.50, 0.17, 0.15) : vec3(0.72, 0.52, 0.18));
	float lead = step(fract(x * 3.6), 0.08) + step(fract(t * 2.4), 0.08);
	col = lead > 0.5 ? vec3(0.16) : mix(glass * 0.8, glass * 1.5, lit);
	rough = 0.3;
	return true;
}

// A fort: great blocks, wider at the foot, a cord of stone, and slits.
bool fort(vec2 q, vec2 uv, float px, float bay, float lit, vec3 wall, inout vec3 col, inout float rough) {
	vec2 b = laid(uv, vec2(1.3, 0.62), px);
	col = mix(wall * (0.80 + 0.28 * b.x), wall * 0.60, b.y * 0.6);
	col *= mix(0.86, 1.0, smoothstep(0.0, 3.0, q.y));
	if (abs(q.y - 6.6) < 0.22) {
		col = wall * 1.16;
		return false;
	}
	float x = abs(q.x - 0.5) * bay_width;
	bool gate = q.y < 4.2 && mod(bay, 7.0) < 1.0;
	if (gate) {
		float arch = q.y < 2.4 ? x : length(vec2(x, q.y - 2.4));
		if (arch < 1.35) {
			bool wood = arch < 1.05;
			col = wood ? vec3(0.32, 0.21, 0.13) * (0.8 + 0.2 * step(0.1, fract(x * 4.0))) : wall * 1.18;
			return wood;
		}
		return false;
	}
	float t = q.y - (q.y > 6.6 ? 8.0 : 3.6);
	if (mod(bay, 2.0) < 1.0 && t > 0.0 && t < 1.3 && x < 0.34) {
		col = wall * 1.15;
		if (x < 0.13 && t > 0.15 && t < 1.15) {
			col = mix(vec3(0.10, 0.10, 0.12), vec3(0.9, 0.7, 0.4), lit);
			return true;
		}
	}
	return false;
}

// A works or a market hall: brick piers and big iron windows under segmental
// arches.
bool works(vec2 q, vec2 uv, float px, float bay, float high, float lit, vec3 wall, inout vec3 col, inout float rough) {
	vec2 b = laid(uv, vec2(0.30, 0.10), px);
	vec3 brick = mix(brick_color, wall, 0.25);
	col = mix(brick * (0.84 + 0.30 * b.x), vec3(0.74, 0.68, 0.59), b.y * 0.7);
	float x = abs(q.x - 0.5) * bay_width;
	float half_bay = bay_width * 0.5;
	if (x > half_bay - 0.28) {
		col *= 1.14;
		return false;
	}
	float tier = tier_of(high, 4.6, 5.6);
	float t = mod(q.y, tier) - 0.9;
	if (t > tier - 1.3) {
		col *= t > tier - 1.15 ? 1.12 : 0.8;
		return false;
	}
	float wide = half_bay - 0.45;
	float top = tier - 2.0 - 0.5 * pow(x / wide, 2.0);
	if (x > wide + 0.16 || t < -0.12 || t > top + 0.24) {
		return false;
	}
	if (x > wide || t < 0.0 || t > top) {
		col = vec3(0.80, 0.74, 0.63);
		return false;
	}
	float bars = step(fract(x * 2.2 + 0.03), 0.07) + step(fract(t * 1.7), 0.06);
	col = bars > 0.5 ? vec3(0.20, 0.27, 0.25) : mix(glass_color, vec3(0.98, 0.82, 0.48), lit);
	rough = 0.25;
	return true;
}

// The Eixample's: sgraffito on the plaster, tall doors under carved heads,
// a pilaster between bays.
bool eixample(vec2 q, vec2 uv, float house, vec2 id, float lit, vec3 wall, vec3 shut, inout vec3 col, inout float rough) {
	vec3 pale = mix(vec3(0.93, 0.89, 0.80), wall, 0.25);
	float kind = hash21(vec2(house, 6.3));
	vec2 g = uv * vec2(2.2, 2.2);
	if (kind < 0.35) { // lozenges
		vec2 c = abs(fract(vec2(g.x + g.y, g.x - g.y) * 0.7) - 0.5);
		col = mix(wall, pale, step(0.40, max(c.x, c.y)) * 0.6);
	} else if (kind < 0.65) { // garlands
		float w = abs(sin(g.x * 2.1) * 0.35 - (fract(g.y * 0.8) - 0.5));
		col = mix(wall, pale, (1.0 - smoothstep(0.04, 0.08, w)) * 0.7);
	}
	if (q.x < 0.07 || q.x > 0.93 || q.y < 0.05) {
		col = pale * 0.96;
	}
	float head = 0.86 + 0.07 * (1.0 - pow(abs(q.x - 0.5) / 0.30, 2.0));
	if (abs(q.x - 0.5) < 0.30 && q.y > 0.05 && q.y < head) {
		col = pale;
	}
	float cut = hash21(id + house) < 0.5 ? 0.0 : 1.1;
	if (abs(q.x - 0.5) > 0.13 && abs(q.x - 0.5) < 0.21 && q.y > 0.07 && q.y < 0.82) {
		col = shut * (0.84 + 0.16 * sin(q.y * 150.0));
		rough = 0.7;
		return true;
	}
	return pane(q, vec4(0.29, 0.07, 0.71, 0.82), cut, shut, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
}

// The modernista houses of a town by the sea: false ashlar, sprays of flowers
// or glazed brick between doors whose stone frames spread at the head.
bool modernista(vec2 q, vec2 uv, float px, float house, vec2 id, float lit, vec3 wall, vec3 shut, inout vec3 col, inout float rough) {
	vec3 stone = mix(vec3(0.84, 0.79, 0.69), wall, 0.18);
	float kind = hash21(vec2(house, 6.3));
	float near = clamp(1.3 - px / 0.05, 0.0, 1.0);
	if (kind < 0.30) {
		vec2 g = uv / vec2(0.94, 0.37);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float joint = max(step(fract(g.y), 0.07), step(fract(g.x), 0.025));
		col = mix(wall, wall * 0.78, joint * near);
	} else if (kind < 0.58) {
		// Sgraffito: stems that wave up between the doors, with round flowers
		vec2 g = vec2((abs(q.x - 0.5) - 0.40) * bay_width, uv.y);
		vec3 ink = mix(stone * 1.06, shut, step(0.8, kind * 1.72) * 0.35);
		float stem = 1.0 - smoothstep(0.018, 0.035, abs(g.x - 0.07 * sin(g.y * 5.2)));
		vec2 f = vec2(g.x + 0.07 * sin(g.y * 5.2), mod(g.y, 1.208) - 0.6);
		float petals = 1.0 - smoothstep(0.0, 0.03, length(f) - 0.10 - 0.03 * sin(atan(f.y, f.x) * 6.0));
		col = mix(wall, ink, clamp(stem + petals, 0.0, 1.0) * 0.85);
	} else if (kind < 0.76) {
		vec2 b = laid(uv, vec2(0.20, 0.10), px);
		vec3 glaze = mix(vec3(0.86, 0.84, 0.76), wall, 0.4);
		col = mix(glaze * (0.92 + 0.14 * b.x), glaze * 0.72, b.y * 0.7);
		rough = 0.45;
	}
	if (q.y < 0.045) {
		col = stone; // the course at each floor
	}
	float x = abs(q.x - 0.5);
	float head = 0.80 + 0.045 * (1.0 - pow(x / 0.19, 2.0));
	float spread = 0.225 + 0.055 * smoothstep(0.64, 0.80, q.y) - 0.02 * smoothstep(0.10, 0.02, q.y);
	if (x < spread && q.y > 0.03 && q.y < head + 0.085) {
		col = stone * (1.0 - 0.16 * smoothstep(0.02, 0.0, head + 0.085 - q.y));
		rough = 0.85;
		vec2 boss = vec2(x * bay_width, (q.y - head - 0.045) * floor_height);
		if (length(boss * vec2(0.7, 1.0)) < 0.10) {
			col = stone * 1.12; // the flower on its keystone
		}
	}
	if (x > 0.19 || q.y < 0.045 || q.y > head) {
		return false;
	}
	float r = hash21(id + house);
	if (x > 0.115 && r > 0.2) {
		col = shut * (0.80 + 0.20 * sin(q.y * 135.0)); // its book shutters, folded
		rough = 0.7;
		return true;
	}
	float cut = r > 0.72 ? 0.0 : (r > 0.2 ? 1.1 : 0.55);
	float wide = r > 0.2 ? 0.115 : 0.19;
	return pane(q, vec4(0.5 - wide, 0.045, 0.5 + wide, head), cut, shut, dot(id, vec2(7.3, 31.7)) + house * 5.1, lit, col, rough);
}

// A glazed bay out over the street: small panes in painted wood over a panel,
// colored ones along the top. `y` is m over the foot.
vec3 glazed_bay(float along, float y, float px, float house, vec3 wall, vec3 shut, float lit, out float rough) {
	float fy = fract((y - 0.12) / floor_height);
	float pick = hash21(vec2(house, 5.5));
	vec3 wood = pick < 0.5 ? vec3(0.86, 0.84, 0.77) : mix(shut, vec3(0.3), 0.12);
	rough = 0.6;
	float cell = 0.45;
	float a = abs(fract(along / cell) - 0.5);
	if (fy < 0.25) {
		return wood * (a < 0.40 && fy > 0.05 && fy < 0.21 ? 0.88 : 1.0);
	}
	float bar = step(0.445, a) + step(fy, 0.275) + step(0.925, fy) + step(abs(fy - 0.72), 0.012);
	if (bar > 0.5) {
		return wood;
	}
	rough = 0.2;
	float seed = floor(along / cell) + house * 3.0;
	if (fy > 0.72) {
		float t = hash21(vec2(floor(along / cell * 2.0), floor(fy * 26.0)) + house);
		vec3 stain = t < 0.22 ? vec3(0.42, 0.36, 0.20) : (t < 0.4 ? vec3(0.19, 0.30, 0.26) : (t < 0.5 ? vec3(0.36, 0.20, 0.17) : vec3(0.36, 0.43, 0.46)));
		return stain * mix(0.75, 1.5, lit);
	}
	return window_glass(vec2(fract(along / cell), (fy - 0.25) / 0.47), floor(along / 1.35) + house, lit);
}

// Glazed tiles, each house's own pattern: flowers, waves or lozenges.
vec3 ceramic(float along, float y, float px, float house) {
	const float TILE = 0.206;
	float near = clamp(1.3 - px / 0.10, 0.0, 1.0);
	vec2 g = vec2(along, y) / TILE;
	vec2 f = fract(g) - 0.5;
	float pick = hash21(vec2(house, 7.7));
	vec3 ground_c = pick < 0.4 ? vec3(0.84, 0.82, 0.72) : (pick < 0.7 ? vec3(0.72, 0.59, 0.26) : vec3(0.26, 0.45, 0.42));
	vec3 ink = pick < 0.4 ? vec3(0.15, 0.31, 0.52) : (pick < 0.7 ? vec3(0.20, 0.40, 0.28) : vec3(0.86, 0.82, 0.68));
	float kind = hash21(vec2(house, 3.9));
	float on;
	if (kind < 0.4) {
		on = step(length(f), 0.24 + 0.12 * cos(atan(f.y, f.x) * 4.0));
	} else if (kind < 0.7) {
		on = step(abs(f.y - 0.24 * sin((g.x) * 6.28318)), 0.12);
	} else {
		on = step(abs(f.x) + abs(f.y), 0.36);
	}
	vec3 mean = mix(ground_c, ink, 0.32);
	vec3 col = mix(ground_c, ink, on);
	col *= 1.0 - 0.3 * step(0.47, max(abs(f.x), abs(f.y)));
	return mix(mean, col, near);
}

float disc(vec2 p, vec2 at, float r) {
	return length(p - at) - r;
}

float slab(vec2 p, vec2 at, vec2 size) {
	vec2 q = abs(p - at) - size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

// A trade's picture on its sign, m from its edge: below 0 inside. `p` is -1 to
// 1 over the sign, and the trades are shop_window's.
float trade_mark(int kind, vec2 p) {
	if (kind == 0) { // two cherries
		float d = min(disc(p, vec2(-0.24, -0.26), 0.25), disc(p, vec2(0.28, -0.18), 0.25));
		d = min(d, abs(disc(p, vec2(0.46, -0.1), 0.62)) + max(0.0, p.x - 0.1) + max(0.0, -0.05 - p.y) - 0.045);
		return min(d, slab(p, vec2(0.22, 0.26), vec2(0.045, 0.24)));
	}
	if (kind == 1) { // an open book
		float side = abs(p.x);
		float leaf = slab(vec2(side, p.y + 0.12 * cos(side * 3.0)), vec2(0.31, 0.06), vec2(0.27, 0.34));
		return leaf;
	}
	if (kind == 2) { // a round loaf, cut across
		float loaf = length((p - vec2(0.0, -0.05)) * vec2(1.0, 1.35)) - 0.58;
		float cuts = abs(fract((p.x + p.y * 0.5) * 2.4 + 0.5) - 0.5) / 2.4 - 0.045;
		return max(loaf, p.y > -0.1 ? -cuts : loaf);
	}
	if (kind == 3) { // a shirt
		float d = slab(p, vec2(0.0, -0.12), vec2(0.3, 0.42));
		vec2 arm = vec2(abs(p.x) - 0.38, p.y - 0.16);
		arm = vec2(arm.x * 0.77 - arm.y * 0.64, arm.x * 0.64 + arm.y * 0.77);
		d = min(d, slab(arm, vec2(0.02, 0.04), vec2(0.16, 0.24)));
		return max(d, -disc(p, vec2(0.0, 0.36), 0.15));
	}
	if (kind == 4) { // a cup, steaming
		float d = slab(p, vec2(-0.08, -0.16), vec2(0.34, 0.24));
		d = min(d, abs(disc(p, vec2(0.32, -0.12), 0.17)) - 0.05);
		d = min(d, slab(p, vec2(-0.02, -0.52), vec2(0.54, 0.04)));
		float wisp = abs(abs(p.x + 0.08) - 0.14 - 0.05 * sin(p.y * 14.0)) - 0.04;
		return min(d, max(wisp, abs(p.y - 0.38) - 0.18));
	}
	// a plant in its pot
	float d = slab(p, vec2(0.0, -0.42), vec2(0.28 + 0.12 * (p.y + 0.42), 0.2));
	vec2 leaf = vec2(abs(p.x), p.y);
	d = min(d, max(disc(leaf, vec2(0.0, 0.22), 0.38), disc(leaf, vec2(0.46, -0.16), 0.44)));
	return min(d, max(abs(p.x) - 0.14 * (1.0 - abs(p.y - 0.24) / 0.4), abs(p.y - 0.24) - 0.4));
}

const float REVEAL = 0.2;  // m, how deep a window is set
const float SHOP_DEEP = 0.38;

// What is painted at `along`, `y` of a front: true in an opening. `cut`: the
// share of bay z that is lost at its low end (x) and its high end (y), where the
// front ends: at a round corner, mostly. `high`: the wall's, where it is known.
bool front(
	float along, float y, float px, vec3 nor, int pattern, float house, float high, vec3 cut, vec3 wall_c, vec3 shut,
	out vec3 wall, out vec3 col, out float rough, out vec3 emit
) {
	float tall = floor_height;
	vec2 wall_uv = vec2(along, y);
	float bay_i = floor(along / bay_width);
	float flr_i = floor(y / tall);
	float bx = fract(along / bay_width);
	float fy = fract(y / tall);
	float plaster = (hash21(floor(wall_uv * 6.0)) - 0.5) * 0.04;
	float mottle = fbm(wall_uv * 0.35);
	wall = wall_c * (0.97 + plaster + (mottle - 0.5) * 0.18 * (0.4 + grime));
	col = wall;
	rough = 0.9;
	emit = vec3(0.0);
	bool opening = false;

	if (pattern >= 6 && pattern <= 8) {
		float lit = evening * 0.5;
		if (pattern == 6) {
			opening = church(vec2(bx, y), wall_uv, px, bay_i, high, lit, wall, col, rough);
		} else if (pattern == 7) {
			opening = fort(vec2(bx, y), wall_uv, px, bay_i, lit, wall, col, rough);
		} else {
			opening = works(vec2(bx, y), wall_uv, px, bay_i, high, lit, wall, col, rough);
		}
		if (opening && rough < 0.35) {
			emit = vec3(1.15, 0.76, 0.40) * lit;
		}
	} else if (flr_i < 1.0 && ground_floor == 2) {
		// A farmhouse: rough wall to the ground, a round-arched door, small barred windows
		col = wall * (0.94 + plaster + (mottle - 0.5) * 0.2);
		bool door = mod(bay_i, 3.0) == 1.0;
		float arch = length(vec2((bx - 0.5) * 1.5, max(fy - 0.46, 0.0)) * vec2(1.0, 1.35));
		float leaf = max(abs(bx - 0.5) * 1.5, 0.0);
		float edge = fy < 0.46 ? leaf : arch;
		if (door && edge < 0.5) {
			opening = edge < 0.4;
			col = plinth_color * (0.9 + 0.25 * hash21(floor(vec2(atan(fy - 0.46, bx - 0.5) * 4.0, 3.0))));
			if (opening) {
				float plank = abs(fract(bx * 9.0) - 0.5);
				col = shut * (0.8 + 0.25 * step(0.08, plank)) * (0.9 + 0.2 * value_noise(vec2(bx * 60.0, fy * 4.0)));
			}
		} else if (!door && abs(bx - 0.5) < 0.17 && abs(fy - 0.56) < 0.19) {
			opening = abs(bx - 0.5) < 0.13 && abs(fy - 0.56) < 0.15;
			col = plinth_color * 1.05;
			if (opening) {
				float bar = step(abs(fract((bx - 0.37) / 0.26 * 4.0) - 0.5), 0.1);
				col = mix(vec3(0.09, 0.1, 0.11), vec3(0.2, 0.17, 0.15), bar);
				rough = 0.5;
			}
		}
	} else if (flr_i < 1.0) {
		// Ground floor: stone plinth course, then an opening per bay
		col = plinth_color * (0.95 + plaster + (mottle - 0.5) * 0.15);
		float seed = bay_i + house * 17.0 + floor(nor.x * 3.0 + nor.z * 7.0) * 101.0;
		float r0 = hash21(vec2(seed, 7.0));
		bool flip = nor.x > 0.5 || nor.z < -0.5;
		// what is left of a bay at the end of the front is a narrower shop
		float bay_w = bay_width;
		if (bay_i == cut.z && cut.x + cut.y > 0.005) {
			float left = 1.0 - cut.x - cut.y;
			bx = left < LEAST_SHOP ? 0.0 : clamp((bx - cut.x) / left, 0.0, 1.0);
			bay_w *= left;
		}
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
				col = roll_shutter(ouv, vec2(bay_w * 0.8, tall * 0.78), px, seed, y, flip, rough);
			} else {
				vec2 size = vec2(bay_w * 0.8, tall * 0.78);
					col = shop_window(ouv, size, px, seed, shut, rough);
				// The street and the sky in the glass
				float glass = step(rough, 0.3);
				float sheen = smoothstep(0.25, 0.75, sin((along + y * 0.7) * 1.9 + seed) * 0.5 + 0.5);
				col *= 1.0 - glass * 0.48 * (1.0 - evening); // darker inside than the street
				col = mix(col, vec3(0.45, 0.55, 0.63), glass * 0.15 * sheen * (1.0 - evening));
				emit = col * vec3(1.15, 0.92, 0.62) * glass * 0.9 * evening * step(0.3, r0);
			}
		} else if (ground_floor == 0 && bx > 0.08 && bx < 0.92 && fy > 0.79 && fy < 0.93) {
			// Painted sign band over the shopfront
			float rs = hash21(vec2(seed, 2.2));
			vec3 sign_col = mix(shut, vec3(0.72, 0.30, 0.18), step(0.55, rs));
			sign_col = mix(sign_col, vec3(0.90, 0.86, 0.76), step(0.82, rs));
			col = sign_col * (0.9 + 0.1 * value_noise(wall_uv * 3.0));
			vec2 at = vec2((bx - 0.08) / 0.84, (fy - 0.79) / 0.14);
			// it reads from left to right for whoever faces the wall
			at.x = flip ? 1.0 - at.x : at.x;
			float letters = shop_name(at, seed, px, 0.84 * bay_w);
			vec3 ink = rs > 0.82 ? shut * 0.8 : vec3(0.97, 0.94, 0.86);
			col = mix(col, ink, letters);
			emit = ink * letters * 0.5 * evening;
			rough = 0.7;
		} else if (street_art > 0.0 && px < 0.05 && y < 2.0) {
			// the stone between two shops, tagged and stickered
			float jamb = bay_i + step(0.5, bx) + floor(nor.x * 3.0 + nor.z * 7.0) * 101.0;
			if (hash21(vec2(jamb, 5.7)) < street_art * 0.8) {
				float wide = 0.2 * bay_w + 0.06;
				float up = 0.9 + 0.7 * hash21(vec2(jamb, 2.9));
				vec2 at = vec2((bx > 0.5 ? bx - 1.0 : bx) * bay_w / wide + 0.5, (y - up) / (wide * 0.5));
				at.x = flip ? 1.0 - at.x : at.x;
				vec4 art = sprayed(at, floor(hash21(vec2(jamb, 8.1)) * (ART_TAGS - 0.01)), px, wide);
				col = mix(col, art.rgb * 0.9, art.a);
			}
		}
		if (fy > 0.94) {
			col = plinth_color * 1.1;
		}
	} else if (row && pattern > 0) {
		vec2 q = vec2(bx, fy);
		vec2 id = vec2(bay_i, flr_i);
		float home = step(0.45, hash21(id + 3.3));
		float lit = evening * home * 0.65;
		if (pattern == 1) {
			opening = flats(q, wall_uv, px, house, id, lit, wall, shut, col, rough);
		} else if (pattern == 2) {
			opening = quarts(q, house, id, lit, wall, shut, col, rough);
		} else if (pattern == 3) {
			opening = stone(q, wall_uv, px, house, id, lit, wall, shut, col, rough);
		} else if (pattern == 5) {
			opening = palace(q, lit, wall, col, rough);
		} else if (pattern == 9) {
			opening = modernista(q, wall_uv, px, house, id, lit, wall, shut, col, rough);
		} else {
			opening = eixample(q, wall_uv, house, id, lit, wall, shut, col, rough);
		}
		if (opening && rough < 0.35) {
			emit = vec3(1.25, 0.80, 0.32) * lit;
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
				col = shut * slat * faded;
				rough = 0.72;
			} else {
				vec2 u = vec2((bx - 0.34) / 0.32, (fy - 0.14) / 0.70);
				col = window_glass(u, rnd * 91.0 + house, evening * step(0.45, rnd) * 0.65);
				if (abs(u.x - 0.5) < 0.028 || min(u.x, 1.0 - u.x) < 0.05 || u.y < 0.02) {
					col = mix(shut, vec3(0.80, 0.79, 0.74), 0.55); // its two leaves
				}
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
	return opening;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wall_c = wall_color;
	vec3 shut = shutter_color;
	float tall = floor_height;
	float house = 0.0;
	int part = v_world_nor.y > 0.6 ? TILES : FRONT;
	int pattern = 0; // Houses.PATTERNS
	float high = 0.0; // m, a landmark's wall (HouseMesh._code)
	if (row) {
		int code = int(UV2.x + 0.5) % 256;
		high = floor((UV2.x + 0.5) / 256.0) * 0.25;
		part = int(UV2.y + 0.5) % 16;
		pattern = int(UV2.y + 0.5) / 16;
		wall_c = walls[code % 16];
		shut = shutters[code / 16];
		house = floor(UV.x + 0.5);
	}
	if (part == TERRACE) {
		// The flat roof's thin red tiles, silvered here and there with paint
		vec2 b = laid(v_world_pos.xz, vec2(0.28, 0.14), fwidth(v_world_pos.x) + fwidth(v_world_pos.z));
		float worn = smoothstep(0.35, 0.85, value_noise(v_world_pos.xz * 0.3 + house));
		vec3 tile = mix(roof_color * (0.86 + 0.25 * b.x), vec3(0.62, 0.50, 0.42), b.y * 0.6);
		ALBEDO = mix(tile, vec3(0.70, 0.69, 0.66), worn * 0.22);
		ROUGHNESS = 0.9;
	} else if (part == CLOTH) {
		// A shop's awning, striped on every other house
		float along = abs(v_world_nor.x) > abs(v_world_nor.z) ? v_world_pos.z : v_world_pos.x;
		float wide = 0.17;
		float band = smoothstep(-0.1, 0.1, sin(along / wide * 3.14159));
		vec3 tint = mix(shut, walls[int(mod(house, 3.0))], 0.25) * 1.25;
		tint = mix(tint, vec3(0.62, 0.20, 0.13), step(0.7, hash21(vec2(house, 4.1))));
		ALBEDO = mix(tint, vec3(0.90, 0.86, 0.76), band * step(0.45, hash21(vec2(house, 9.7))));
		ROUGHNESS = 0.92;
		EMISSION = ALBEDO * vec3(1.0, 0.75, 0.45) * 0.35 * evening;
	} else if (part == SIGN) {
		// A sign hung out over the street on its arm, with what the shop beside
		// it sells on both its faces, lit at night
		float pick = hash21(vec2(house, 1.7));
		vec3 tint = pick < 0.3 ? vec3(0.07, 0.30, 0.19) : (pick < 0.55 ? vec3(0.50, 0.11, 0.09) : (pick < 0.8 ? vec3(0.62, 0.40, 0.10) : vec3(0.09, 0.19, 0.36)));
		vec3 cream = vec3(0.95, 0.90, 0.78);
		vec2 at = vec2((UV.x - house) / 0.4, 0.0);
		ALBEDO = tint;
		if (abs(at.x) > 0.001) { // a face, not the board's edge
			bool far = UV.y > 1.5;
			at.y = (UV.y - (far ? 2.0 : 0.0)) * 2.0 - 1.0;
			bool row_x = abs(v_world_nor.x) > 0.5;
			float bay = floor((row_x ? v_world_pos.x : v_world_pos.z) / bay_width - 0.5);
			float front_n = floor((row_x ? 7.0 : 3.0) * (far ? 1.0 : -1.0));
			int kind = trade_of(bay + house * 17.0 + front_n * 101.0);
			float soft = max(fwidth(at.y), 0.01);
			float field = slab(at, vec2(0.0), vec2(0.84)) ;
			ALBEDO = mix(tint, cream, smoothstep(soft, -soft, field));
			ALBEDO = mix(ALBEDO, tint, smoothstep(soft, -soft, trade_mark(kind, at * 1.15)));
		}
		ROUGHNESS = 0.5;
		EMISSION = ALBEDO * 1.1 * evening;
	} else if (part == TOWER) {
		// A corner tower: UV.x also says how far round it this is, and a tall
		// window stands in every other face of each storey
		float u = (UV.x - house) / 0.8 + 0.5;
		float bx = abs(fract(u * 7.0) - 0.5);
		float fy = fract(UV.y / tall);
		float top = 0.80 - 0.5 * bx * bx;
		vec3 stone = mix(wall_c, vec3(0.90, 0.86, 0.77), 0.45);
		vec3 col = stone * (0.95 + 0.08 * value_noise(vec2(u * 40.0, UV.y * 2.0)));
		ROUGHNESS = 0.9;
		if (bx < 0.27 && fy > 0.12 && fy < top + 0.05) {
			col = vec3(0.90, 0.87, 0.79);
			if (bx < 0.21 && fy > 0.15 && fy < top) {
				float lit = evening * step(0.4, hash21(vec2(floor(u * 7.0) + house, floor(UV.y / tall))));
				bool bar = bx < 0.018 || abs(fy - 0.58) < 0.012;
				col = bar ? shut : mix(glass_color, vec3(0.98, 0.82, 0.48), lit * 0.65);
				EMISSION = bar ? vec3(0.0) : vec3(1.25, 0.80, 0.32) * lit * 0.6;
				ROUGHNESS = bar ? 0.6 : 0.2;
			}
		}
		if (fy < 0.05) {
			col = vec3(0.86, 0.82, 0.73);
		}
		ALBEDO = col;
	} else if (part == DOME) {
		// Glazed scales, each house's in its own color
		float u = (UV.x - house) / 0.8 + 0.5;
		vec2 s = vec2(u * 36.0, UV.y * 4.5);
		s.x += 0.5 * mod(floor(s.y), 2.0);
		vec2 f = fract(s) - vec2(0.5, 0.0);
		float edge = smoothstep(0.42, 0.52, length(f * vec2(1.0, 0.62)));
		float near = clamp(1.3 - fwidth(UV.y) * 9.0, 0.0, 1.0);
		float pick = hash21(vec2(house, 6.1));
		vec3 glaze = pick < 0.34 ? vec3(0.13, 0.42, 0.43) : (pick < 0.6 ? vec3(0.16, 0.30, 0.52) : (pick < 0.82 ? vec3(0.62, 0.27, 0.16) : vec3(0.72, 0.52, 0.17)));
		float shade = 0.82 + 0.4 * hash21(floor(s) + house);
		ALBEDO = glaze * mix(1.0, shade * (1.0 - 0.45 * edge), near);
		ROUGHNESS = 0.35;
	} else if (part == GREEN) {
		// A garden behind the houses, and its trees
		float leaf = value_noise(v_world_pos.xz * 1.7 + v_world_pos.y);
		vec3 green = mix(vec3(0.36, 0.49, 0.20), vec3(0.52, 0.60, 0.26), hash21(vec2(house, 3.3)));
		ALBEDO = green * (0.72 + 0.5 * leaf);
		ROUGHNESS = 0.95;
	} else if (part == GLAZED || part == CERAMIC) {
		float along = abs(v_world_nor.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		float px = fwidth(along) + fwidth(UV.y);
		if (part == CERAMIC) {
			ALBEDO = ceramic(along, UV.y, px, house);
			ROUGHNESS = 0.3;
		} else {
			float lit = evening * step(0.4, hash21(vec2(house, floor(UV.y / tall)))) * 0.65;
			float rough;
			ALBEDO = glazed_bay(along, UV.y, px, house, wall_c, shut, lit, rough);
			ROUGHNESS = rough;
			EMISSION = rough < 0.3 ? vec3(1.25, 0.80, 0.32) * lit * 0.6 : vec3(0.0);
		}
	} else if (part >= DARK) {
		ALBEDO = part == DARK ? vec3(0.23, 0.24, 0.25) : vec3(0.80, 0.77, 0.71);
		ROUGHNESS = 0.7;
	} else if (part == BLANK) {
		// A party wall: render over brick, patched, with nobody's windows in it
		vec2 at = vec2(abs(v_world_nor.x) > 0.5 ? v_world_pos.z : v_world_pos.x, UV.y);
		vec2 b = laid(at, vec2(0.30, 0.10), fwidth(at.y) + fwidth(at.x));
		vec3 bare = mix(brick_color * (0.85 + 0.3 * b.x), vec3(0.72, 0.66, 0.57), b.y * 0.7);
		float bared = 0.16 + 0.62 * flaking;
		float cover = smoothstep(bared, bared + 0.03, fbm(at * 0.22 + house * 3.7));
		float stain = value_noise(vec2(at.x * 3.0, at.y * 0.25));
		ALBEDO = mix(mix(bare, wall_c, 0.3), wall_c * 0.94, cover) * (1.0 - 0.28 * grime * stain);
		ROUGHNESS = 0.94;
	} else if (part == TILES) {
		// Roof: terracotta clay tiles, sun-faded and patched
		vec2 ruv = v_world_pos.xz * 1.4;
		float rib = 0.5 + 0.5 * sin(ruv.x * 6.28318);
		float tile = (hash21(floor(ruv)) - 0.5) * 0.1;
		float fade = (value_noise(v_world_pos.xz * 0.25) - 0.5) * 0.2 * (0.5 + grime);
		ALBEDO = roof_color * (0.9 + 0.12 * rib + tile + fade);
		ROUGHNESS = 0.86;
	} else {
		float along = abs(v_world_nor.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		float y = max(row ? UV.y : v_world_pos.y - base_y, 0.0);
		float px = fwidth(along) + fwidth(y);
		vec3 wall;
		vec3 col;
		float rough;
		vec3 emit;
		vec3 cut = vec3(0.0, 0.0, floor(along / bay_width));
		if (row) {
			float lost = (UV.x - house) / LOST;
			cut.xy = vec2(max(lost, 0.0), max(-lost, 0.0));
		}
		bool opening = front(along, y, px, v_world_nor, pattern, house, high, cut, wall_c, shut, wall, col, rough, emit);
		vec2 wall_uv = vec2(along, y);
		float flr_i = floor(y / tall);
		float fy = fract(y / tall);
		float mottle = fbm(wall_uv * 0.35);
		if (opening && px < 0.06) {
			// Every opening is sunk in the wall: look where the eye's ray meets
			// the back of it, or the side it meets first.
			vec3 eye = normalize(v_world_pos - CAMERA_POSITION_WORLD);
			float into = max(-dot(eye, v_world_nor), 0.12);
			bool whole = pattern >= 6 && pattern <= 8; // its openings pass from floor to floor
			float deep = flr_i < 1.0 && !whole ? SHOP_DEEP : REVEAL;
			vec2 slide = vec2(abs(v_world_nor.x) > 0.5 ? eye.z : eye.x, eye.y) / into * deep;
			vec3 back_col;
			float back_rough;
			vec3 back_emit;
			if (front(along + slide.x, max(y + slide.y, 0.0), px, v_world_nor, pattern, house, high, cut, wall_c, shut, wall, back_col, back_rough, back_emit)
					&& (whole || floor(y / tall) == floor(max(y + slide.y, 0.0) / tall))) {
				col = back_col;
				rough = back_rough;
				emit = back_emit;
				// the head of the opening keeps the light off its top
				vec3 c0;
				float r0;
				vec3 e0;
				if (!front(along + slide.x, y + slide.y + deep * 1.3, px, v_world_nor, pattern, house, high, cut, wall_c, shut, wall, c0, r0, e0)) {
					col *= 0.55;
				}
			} else {
				// its cheek, and the sill or the head
				col = wall * (abs(slide.y) > abs(slide.x) && slide.y > 0.0 ? 0.5 : 0.72);
				rough = 0.9;
				emit = vec3(0.0);
			}
		}

		// Render flaked off to the brick, never across an opening
		if (!opening && flaking > 0.0 && pattern < 6) {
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
