shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "cloth.gdshaderinc"
// A crowd person or NPC dog (docs/specs/people.md, How they look): one mesh
// for the whole crowd, posed and dressed per instance. Vertex COLOR tags
// each part: r = region (what color it wears), g = limb (what swings),
// b = feature (shown only when the instance's mask has that bit), a = how
// dark the hollow it lies in is. INSTANCE_CUSTOM: x = gait phase (rad),
// y = swing (rad; below 0 somebody chatting, below -0.5 sitting), z = outfit seed (0-127) + 128 * bow (0-15), w = feature
// mask. The web renderer keeps these as half floats: whole up to 2048.

uniform bool quadruped = false;
uniform float hip_y = 0.66;
uniform float shoulder_y = 1.115;
uniform float elbow_y = 0.898;
uniform float knee_y = 0.37;
uniform float neck_y = 1.205;
uniform float leg_z = 0.17;
uniform vec3 tail = vec3(0.0, 0.43, 0.23);
uniform vec3 eye_at = vec3(0.06, 1.411, -0.128);
uniform float eye_r = 0.05;
uniform float outward = 0.17;  // rad, the arms at rest
uniform float shoulder_x = 0.15;
// A casteller (CastellersView): the colla's shirt and white trousers, a black
// sash, and arms up by this much (rad: left, right).
uniform bool colla = false;
uniform vec3 shirt : source_color = vec3(0.62, 0.13, 0.2);
uniform vec2 lift = vec2(0.0);
uniform bool helmet = false;  // the cap has no peak
// Someone riding (HazardView): hips on the saddle, ankles and hands where
// these say (y and z in their own frame), feet going round if they pedal.
uniform bool riding = false;
uniform vec2 foot = vec2(0.2, -0.3);
uniform vec2 grip = vec2(0.8, -0.45);
uniform float pedal = 0.0;  // m, the crank
uniform float lean = 0.0;  // rad, over the bars
// Somebody in the sea (SeaSwimmers): in a swimsuit, barefoot, and with a swing they
// do the crawl, lying the way the instance lies.
uniform bool bathing = false;
// Dancing hand in hand (SardanaView): arms this far out from their sides.
uniform bool dancing = false;
uniform float raise = 1.0;  // rad
uniform float crouch = 0.0;  // rad, each thigh: on a board, knees bent
uniform float stance = 0.0;  // rad, each leg out to its side

// Shared with view/crowd_bodies.gd: which seeds are the old and the children.
const uint OLD = 96u, CHILD = 112u;

const int TOP = 0, BOTTOM = 1, SKIN = 2, HAIR = 3, SHOES = 4, ACCENT = 5, SCREEN = 6, EYES = 7, DARK = 8;
const int LEASH = 0, SKIRT = 1, LONG = 2, CAP = 4, PHONE = 5, SHORT = 6, BUN = 7, CURLS = 8, BEARD = 9, HAT = 11, PACK = 12;

// sRGB palettes; the seed picks one of each.
const vec3 TOPS[12] = vec3[12](
	vec3(0.86, 0.40, 0.28), vec3(0.22, 0.36, 0.52), vec3(0.95, 0.91, 0.82),
	vec3(0.28, 0.50, 0.38), vec3(0.56, 0.40, 0.62), vec3(0.93, 0.70, 0.24),
	vec3(0.19, 0.20, 0.25), vec3(0.56, 0.72, 0.84), vec3(0.76, 0.27, 0.34),
	vec3(0.52, 0.45, 0.34), vec3(0.94, 0.66, 0.62), vec3(0.16, 0.52, 0.54));
const vec3 BOTTOMS[7] = vec3[7](
	vec3(0.20, 0.28, 0.44), vec3(0.18, 0.18, 0.21), vec3(0.66, 0.57, 0.42),
	vec3(0.38, 0.48, 0.62), vec3(0.48, 0.33, 0.25), vec3(0.78, 0.74, 0.67),
	vec3(0.36, 0.42, 0.30));
const vec3 SKINS[7] = vec3[7](
	vec3(0.98, 0.80, 0.68), vec3(0.93, 0.70, 0.54), vec3(0.82, 0.58, 0.41),
	vec3(0.62, 0.41, 0.29), vec3(0.45, 0.29, 0.21), vec3(0.96, 0.75, 0.61),
	vec3(0.87, 0.65, 0.47));
const vec3 HAIRS[7] = vec3[7](
	vec3(0.20, 0.13, 0.10), vec3(0.38, 0.23, 0.14), vec3(0.12, 0.10, 0.11),
	vec3(0.80, 0.60, 0.32), vec3(0.80, 0.78, 0.76), vec3(0.62, 0.27, 0.13),
	vec3(0.28, 0.17, 0.11));
const vec3 SHOE[5] = vec3[5](
	vec3(0.93, 0.91, 0.87), vec3(0.20, 0.20, 0.23), vec3(0.50, 0.32, 0.20),
	vec3(0.80, 0.30, 0.25), vec3(0.32, 0.50, 0.64));
const vec3 ACCENTS[7] = vec3[7](
	vec3(0.84, 0.74, 0.54), vec3(0.20, 0.32, 0.58), vec3(0.78, 0.22, 0.20),
	vec3(0.28, 0.28, 0.31), vec3(0.92, 0.66, 0.20), vec3(0.34, 0.54, 0.42),
	vec3(0.90, 0.50, 0.40));
const vec3 IRISES[5] = vec3[5](
	vec3(0.42, 0.25, 0.12), vec3(0.30, 0.18, 0.10), vec3(0.26, 0.46, 0.58),
	vec3(0.34, 0.48, 0.28), vec3(0.46, 0.32, 0.14));
const vec3 COATS[8] = vec3[8](
	vec3(0.86, 0.55, 0.28), vec3(0.25, 0.22, 0.22), vec3(0.96, 0.93, 0.87),
	vec3(0.74, 0.36, 0.20), vec3(0.88, 0.75, 0.55), vec3(0.47, 0.32, 0.22),
	vec3(0.58, 0.59, 0.62), vec3(0.92, 0.66, 0.38));
const vec3 STRAW = vec3(0.76, 0.63, 0.41);
const vec3 CREAM = vec3(0.97, 0.94, 0.88);
const vec3 GLOW = vec3(0.80, 0.90, 1.0);

varying vec3 v_rest;  // the point on the unposed body
varying vec3 v_color;
varying float v_shade;
varying flat vec3 v_second;
varying flat vec3 v_skin;
varying flat vec3 v_iris;
varying flat ivec4 v_what;  // region, pattern, limb, mask
varying flat vec4 v_mood;  // gaze right and up (rad), lid (rad), smile
varying flat vec2 v_cut;  // m down the arm and up the leg where cloth ends
varying flat float v_open;  // the mouth, 0-1
varying flat vec4 v_cloth;  // what the top is of, the bottoms', freckles, and a roll
varying flat float v_hat;
varying vec3 v_seen;  // the point in view space


uint mix_seed(uint s, uint k) {
	uint h = (s + 1u) * 2654435761u ^ (k * 40503u);
	h ^= h >> 15u;
	h *= 2246822519u;
	h ^= h >> 13u;
	return h;
}

float roll(uint seed, uint k) {
	return float(mix_seed(seed, k) % 1000u) / 999.0;
}

// The web renderer (`srgb`) takes colors as they are.
vec3 linear(vec3 c, bool srgb) {
	return srgb ? c : pow(c, vec3(2.2));
}

vec3 pick(int region, uint seed) {
	if (region == EYES) return CREAM;
	if (region == DARK) return vec3(0.10, 0.09, 0.10);
	if (region == ACCENT) return ACCENTS[mix_seed(seed, 6u) % 7u];
	if (quadruped) {
		vec3 coat = COATS[mix_seed(seed, 1u) % 8u];
		return region == HAIR && mix_seed(seed, 8u) % 3u > 0u ? coat * 0.62 : coat;  // darker ears
	}
	if (region == TOP) return TOPS[mix_seed(seed, 1u) % 12u];
	if (region == BOTTOM) return BOTTOMS[mix_seed(seed, 2u) % 7u];
	uint tan = mix_seed(seed, 3u) % 7u;
	if (region == SKIN) return SKINS[tan];
	if (region == HAIR && seed >= OLD && seed < CHILD) return mix(vec3(0.5, 0.48, 0.47), vec3(0.8, 0.79, 0.77), roll(seed, 4u));
	if (region == HAIR) {
		uint hair = mix_seed(seed, 4u) % 7u;
		hair = seed >= CHILD && hair == 4u ? 1u : hair;  // no gray on a child
		return HAIRS[tan == 3u || tan == 4u ? (hair == 3u ? 2u : hair == 5u ? 6u : hair) : hair];
	}
	if (region == SHOES) return SHOE[mix_seed(seed, 5u) % 5u];
	return GLOW;
}

mat3 about_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

mat3 about_y(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

void swing_x(inout vec3 p, inout vec3 n, vec3 pivot, float a) {
	mat3 m = about_x(a);
	p = m * (p - pivot) + pivot;
	n = m * n;
}

void swing_y(inout vec3 p, inout vec3 n, vec3 pivot, float a) {
	mat3 m = about_y(a);
	p = m * (p - pivot) + pivot;
	n = m * n;
}

void swing_z(inout vec3 p, inout vec3 n, vec3 pivot, float a) {
	float c = cos(a);
	float s = sin(a);
	mat3 m = mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
	p = m * (p - pivot) + pivot;
	n = m * n;
}

// How far down the arm a resting point is, and the arm's middle there.
float down_arm(vec3 p, out vec3 middle) {
	vec3 root = vec3(sign(p.x) * shoulder_x, shoulder_y, 0.005);
	vec3 along = vec3(sign(p.x) * sin(outward), -cos(outward), 0.0);
	float s = dot(p - root, along);
	middle = root + along * s;
	return s;
}

// No two of them quite the same: noses, jaws and what they had for lunch.
void shape_person(inout vec3 p, inout vec3 n, int region, int limb, int feature, uint seed, int mask) {
	if (limb == 0 && (region == SKIN || feature == BEARD)) {
		vec3 tip = p - vec3(0.0, neck_y + 0.152, -0.186);
		p += (tip + vec3(0.0, 0.0, -0.014)) * exp(-dot(tip, tip) / 0.0016) * mix(-0.3, 0.55, roll(seed, 11u));
		p.x *= 1.0 + mix(-0.13, 0.15, roll(seed, 12u)) * smoothstep(0.22, 0.05, p.y - neck_y);
	}
	if (feature == SHORT && ((mask >> CAP) & 1) == 1) {
		// flat under a cap
		vec3 crown = vec3(0.0, neck_y + 0.24, 0.015);
		p = mix(p, crown + (p - crown) * 0.76, smoothstep(neck_y + 0.26, neck_y + 0.36, p.y));
	}
	bool hair = feature == SHORT || feature == LONG || feature == BUN || feature == CURLS;
	if (hair && ((mask >> HAT) & 1) == 1) {
		vec3 crown = vec3(0.0, neck_y + 0.27, 0.015);
		p = mix(p, crown + (p - crown) * vec3(0.8, 0.62, 0.8), smoothstep(neck_y + 0.3, neck_y + 0.35, p.y));
	}
	if (helmet && feature == CAP) {
		p.y -= 0.022;
		p.z = max(p.z, -0.205 + 0.35 * abs(p.x));  // a helmet has no peak
	}
	bool child = seed >= CHILD;
	float stout = child ? 0.0 : max(smoothstep(0.35, 1.0, roll(seed, 13u)), seed >= OLD ? 0.5 : 0.0);
	if (limb == 0 && p.y < shoulder_y) {
		float at = (p.y - 0.82) / 0.17;
		float belly = stout * exp(-at * at);
		p.xz *= 1.0 + 0.3 * belly;
		p.z *= p.z < 0.0 ? 1.0 + 0.3 * belly : 1.0;
	} else if (limb >= 3) {
		p.x += sign(p.x) * 0.03 * stout * smoothstep(1.1, 0.8, p.y);
	}
	// broad shoulders or broad hips, and a head that is a grown person's
	float broad = child ? -0.018 : mix(-0.02, 0.034, roll(seed, 22u));
	float hips = child ? 0.0 : mix(-0.07, 0.16, roll(seed, 23u));
	bool head = limb == 0 && (region == SKIN || region == HAIR || region == EYES || (region == DARK && feature != PACK) || feature == CAP || feature == HAT);
	if (head) {
		vec3 neck = vec3(0.0, neck_y - 0.01, -0.006);
		p = neck + (p - neck) * (child ? 1.0 : mix(0.79, 0.93, roll(seed, 24u)));
	} else if (limb == 0) {
		float at = (p.y - 0.7) / 0.13;
		p.xz *= region == BOTTOM && feature != SKIRT ? mix(1.0, 0.6, smoothstep(0.73, 0.61, p.y)) : 1.0;  // trousers, not a nappy
		p.x *= 1.0 + broad / 0.17 * smoothstep(0.88, 1.08, p.y) + hips * exp(-at * at);
	} else if (limb >= 3) {
		p.x += sign(p.x) * broad;
	} else if (region == BOTTOM) {
		vec3 middle = vec3(sign(p.x) * 0.078, p.y, 0.0);
		p = middle + (p - middle) * (1.0 + 0.22 * smoothstep(0.36, 0.62, p.y));
		p.z *= 1.0 + 0.1 * smoothstep(0.5, 0.66, p.y);
	}
	if (region == BOTTOM && feature != SKIRT) {
		// hips and thighs are one pair of trousers, lit as one
		vec3 round_it = normalize(vec3(p.x / 0.026, -0.4, p.z / 0.015));
		n = normalize(mix(n, round_it, 0.85 * smoothstep(0.5, 0.63, p.y)));
	}
}

// Longer legs than a child's, for who stands and walks; CrowdBodies.legs is the same sum.
float legs_of(uint seed) {
	return seed >= CHILD ? 0.0 : seed >= OLD ? mix(0.02, 0.08, roll(seed, 25u)) : mix(0.08, 0.2, roll(seed, 25u));
}

void grow(inout vec3 p, inout vec3 n, vec3 rest, int limb, int feature, uint seed) {
	if (seed >= OLD && seed < CHILD && limb != 1 && limb != 2 && feature != SKIRT) {
		float stoop = mix(0.05, 0.3, roll(seed, 26u));
		if (limb == 0) {
			swing_x(p, n, vec3(0.0, neck_y, 0.0), stoop * 0.8 * smoothstep(neck_y - 0.035, neck_y + 0.025, rest.y));
		}
		swing_x(p, n, vec3(0.0, hip_y, 0.0), -stoop * (limb == 0 ? smoothstep(hip_y, hip_y + 0.2, rest.y) : 1.0));
	}
	float more = legs_of(seed);
	bool below = (limb == 1 || limb == 2 || feature == SKIRT) && p.y < hip_y;
	p.y = below ? p.y * (1.0 + more) : p.y + more * hip_y;
}

// Two joints that reach: x is how far forward the first swings, y how much
// the second folds, for an end at d (y, z) from the first.
vec2 reach(vec2 d, float a, float b) {
	float far = clamp(length(d), abs(a - b) + 0.001, a + b - 0.001);
	float first = acos(clamp((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0));
	float fold = PI - acos(clamp((a * a + b * b - far * far) / (2.0 * a * b), -1.0, 1.0));
	return vec2(first, fold);
}

void pose_rider(inout vec3 p, inout vec3 n, vec3 rest, int region, int limb, float phase, float glance) {
	if (limb == 1 || limb == 2) {
		float turn = phase + (limb == 2 ? 0.0 : PI);
		vec2 d = foot + pedal * vec2(cos(turn), -sin(turn)) - vec2(hip_y, 0.0);
		vec2 bent = reach(d, hip_y - knee_y, knee_y - 0.07);
		float thigh = atan(-d.y, -d.x) + bent.x;
		if (region == SHOES) {
			swing_x(p, n, vec3(0.0, 0.07, 0.0), bent.y - thigh);  // flat on whatever it is on
		}
		swing_x(p, n, vec3(0.0, knee_y, 0.0), -bent.y * smoothstep(knee_y + 0.05, knee_y - 0.05, rest.y));
		swing_x(p, n, vec3(0.0, hip_y, 0.0), thigh);
		return;
	}
	float up = limb == 0 ? smoothstep(hip_y, hip_y + 0.2, rest.y) : 1.0;
	if (limb >= 3) {
		// the bars, seen from a chest that leans over them
		float c = cos(lean);
		float s = sin(lean);
		vec2 g = grip - vec2(hip_y, 0.0);
		g = vec2(c * g.x - s * g.y, s * g.x + c * g.y) + vec2(hip_y - shoulder_y, -0.005);
		vec2 bent = reach(g, shoulder_y - elbow_y, 0.265);
		swing_x(p, n, vec3(0.0, elbow_y, 0.005), bent.y * smoothstep(elbow_y + 0.045, elbow_y - 0.045, rest.y));
		swing_x(p, n, vec3(0.0, shoulder_y, 0.005), atan(-g.y, -g.x) - bent.x);
	} else {
		float on = smoothstep(neck_y - 0.035, neck_y + 0.025, rest.y);
		swing_y(p, n, vec3(0.0, neck_y, 0.0), glance * on);
		swing_x(p, n, vec3(0.0, neck_y, 0.0), lean * 0.8 * on);  // eyes on the road
	}
	swing_x(p, n, vec3(0.0, hip_y, 0.0), -lean * up);
}

// On a bench or a chair: knees at its edge, feet flat, hands in the lap, or
// one round a phone or going along with what they say.
void pose_seated(inout vec3 p, inout vec3 n, vec3 rest, int region, int limb, vec4 gait, int mask, float t) {
	bool phone = ((mask >> PHONE) & 1) == 1;
	if (limb == 1 || limb == 2) {
		float side = limb == 1 ? -1.0 : 1.0;
		vec2 at = vec2(0.24, -0.34 - 0.05 * side * sin(t * 0.13));
		vec2 bent = reach(at - vec2(hip_y, 0.0), hip_y - knee_y, knee_y - 0.07);
		float thigh = atan(-at.y, hip_y - at.x) + bent.x;
		if (region == SHOES) {
			swing_x(p, n, vec3(0.0, 0.07, 0.0), bent.y - thigh);
		}
		swing_x(p, n, vec3(0.0, knee_y, 0.0), -bent.y * smoothstep(knee_y + 0.05, knee_y - 0.05, rest.y));
		swing_x(p, n, vec3(0.0, hip_y, 0.0), thigh * smoothstep(hip_y + 0.05, hip_y - 0.05, rest.y));
		return;
	}
	if (limb >= 3) {
		float talk = smoothstep(0.2, 0.9, sin(t * 0.7)) * (0.5 + 0.5 * sin(t * 3.1)) * (limb == 3 ? 1.0 : 0.4);
		bool reads = limb == 4 && phone;
		float bend = reads ? 1.6 : 0.95 + talk * 0.7;
		swing_x(p, n, vec3(0.0, elbow_y, 0.005), bend * smoothstep(elbow_y + 0.045, elbow_y - 0.045, rest.y));
		swing_x(p, n, vec3(0.0, shoulder_y, 0.005), reads ? 0.4 : 0.32 + talk * 0.2);
	} else {
		float on = smoothstep(neck_y - 0.035, neck_y + 0.025, rest.y);
		swing_y(p, n, vec3(0.0, neck_y, 0.0), gait.w * on);
		swing_x(p, n, vec3(0.0, neck_y, 0.0), -(phone ? 0.3 : 0.0) * on);
		float lap = rest.y < hip_y + 0.12 ? smoothstep(0.84, 0.42, rest.y) : 0.0;
		p = mix(p, vec3(p.x * 1.05, hip_y + 0.02 - 0.05 * lap, -0.32 * lap + rest.z * 0.4), lap);  // a skirt over the knees
	}
}

void pose_person(inout vec3 p, inout vec3 n, vec3 rest, int region, int limb, int feature, vec4 gait, int mask, float t) {
	float phase = gait.x;
	float swing = max(gait.y, 0.0);
	float bow = gait.z;
	float idle = max(-gait.y, 0.0) / 0.3 * (1.0 - min(bow * 4.0, 1.0));
	bool phone = ((mask >> PHONE) & 1) == 1;
	if (limb == 1 || limb == 2) {
		// The leg swinging forward lifts its foot: the knee folds as it
		// comes through, which gives the stride its weight.
		float side = limb == 2 ? PI : 0.0;
		float fold = max(0.0, cos(phase + side)) * swing * 2.0 + swing * 0.12;
		swing_x(p, n, vec3(0.0, knee_y, 0.0), -fold * smoothstep(knee_y + 0.05, knee_y - 0.05, rest.y));
		if (crouch > 0.0) {
			if (region == SHOES) {
				swing_x(p, n, vec3(0.0, 0.07, 0.0), crouch);  // flat on the board
			}
			swing_x(p, n, vec3(0.0, knee_y, 0.0), -2.0 * crouch * smoothstep(knee_y + 0.05, knee_y - 0.05, rest.y));
		}
		swing_x(p, n, vec3(0.0, hip_y, 0.0), sin(phase + side) * swing + crouch);
		swing_z(p, n, vec3(sign(rest.x) * 0.08, hip_y, 0.0), sign(rest.x) * stance);
	} else if (limb >= 3) {
		// Arms swing against the leg on their side, elbows a little bent; a
		// phone is held up to read, a leash out in front.
		bool right = limb == 4;
		float a = sin(phase + (right ? 0.0 : PI)) * swing * 0.8;
		float bend = 0.2 + swing * 0.8;
		if (right && phone) {
			a = 0.45;
			bend = 1.55;
		} else if (right && (mask & 1) == 1) {
			a = a * 0.2 + 0.05;
			bend = 1.35;
		}
		if (idle > 0.0 && !(right && (phone || (mask & 1) == 1))) {
			// hands that go along with what is being said, or rest
			float talk = smoothstep(0.1, 0.8, sin(t * 0.61 + (right ? 1.0 : 0.0)));
			a += idle * talk * (0.45 + 0.16 * sin(t * 4.3));
			bend += idle * talk * (1.05 + 0.3 * sin(t * 3.7 + 1.0));
		}
		if (colla) {
			a = right ? lift.y : lift.x;
			bend = 0.12;
		}
		if (dancing) {
			a = 0.0;
			bend = 0.1;
		}
		swing_x(p, n, vec3(0.0, elbow_y, 0.005), bend * smoothstep(elbow_y + 0.045, elbow_y - 0.045, rest.y));
		swing_x(p, n, vec3(0.0, shoulder_y, 0.005), a);
		if (dancing) {
			swing_z(p, n, vec3(sign(rest.x) * shoulder_x, shoulder_y, 0.0), sign(rest.x) * (raise - outward));
		}
	} else if (feature == SKIRT) {
		// it follows whichever leg is out
		float low = smoothstep(0.84, 0.42, rest.y);
		p.z += low * sin(phase) * swing * 0.14 * -sign(p.x) * smoothstep(0.0, 0.08, abs(p.x));
		p.z *= 1.0 + low * abs(sin(phase)) * swing * 0.7;
	}
	if (limb != 1 && limb != 2) {
		// shoulders turn against the hips
		float up = limb == 0 ? smoothstep(hip_y, shoulder_y, rest.y) : 1.0;
		swing_y(p, n, vec3(0.0), sin(phase) * swing * 0.28 * up);
		if (limb == 0) {
			float on = feature == LONG ? smoothstep(0.98, 1.2, rest.y) : smoothstep(neck_y - 0.035, neck_y + 0.025, rest.y);
			vec3 pivot = vec3(0.0, neck_y, 0.0);
			swing_y(p, n, pivot, (gait.w - sin(phase) * swing * 0.28) * on);
			swing_x(p, n, pivot, -(phone ? 0.24 : 0.0) * on);
		}
		// Bent over a dog, the free hand held out to her (CrowdView).
		if (bow > 0.0) {
			// the waist folds over a hand's breadth; arms go with the chest
			float with = limb == 0 ? smoothstep(hip_y - 0.02, hip_y + 0.2, rest.y) : 1.0;
			if (limb == 3) {
				swing_x(p, n, vec3(0.0, shoulder_y, 0.0), bow * 0.9);
			}
			swing_x(p, n, vec3(0.0, hip_y, 0.0), -bow * 0.7 * with);
		}
	}
	// weight on one leg, then the other
	p.x += idle * 0.035 * sin(t * 0.37) * smoothstep(0.1, hip_y, rest.y) * (1.0 - 0.6 * smoothstep(hip_y, neck_y, rest.y));
	p.y += (abs(cos(phase)) - 0.5) * swing * 0.05 - (hip_y - 0.07) * (1.0 - cos(crouch) * cos(stance));
}

// The crawl: an arm goes round over the water as the other pulls under it.
void pose_crawl(inout vec3 p, inout vec3 n, vec3 rest, int limb, float phase) {
	if (limb == 1 || limb == 2) {
		float beat = sin(phase * 3.0 + (limb == 2 ? PI : 0.0));
		swing_x(p, n, vec3(0.0, knee_y, 0.0), -(0.18 + 0.14 * beat) * smoothstep(knee_y + 0.05, knee_y - 0.05, rest.y));
		swing_x(p, n, vec3(0.0, hip_y, 0.0), 0.2 * beat);
	} else if (limb >= 3) {
		float a = -phase - (limb == 4 ? PI : 0.0);
		float over = max(-sin(a), 0.0);  // the elbow folds as it comes over
		swing_x(p, n, vec3(0.0, elbow_y, 0.005), (0.15 + 0.7 * over) * smoothstep(elbow_y + 0.045, elbow_y - 0.045, rest.y));
		swing_x(p, n, vec3(0.0, shoulder_y, 0.005), a);
	} else {
		float on = smoothstep(neck_y - 0.035, neck_y + 0.025, rest.y);
		swing_x(p, n, vec3(0.0, neck_y, 0.0), 0.95 * on);  // eyes ahead
		swing_y(p, n, vec3(0.0), sin(phase) * 0.3 * smoothstep(hip_y, shoulder_y, rest.y) * (1.0 - on));
	}
}

void pose_dog(inout vec3 p, inout vec3 n, vec3 rest, int limb, vec4 gait, uint seed) {
	float phase = gait.x;
	float swing = gait.y;
	if (limb >= 1 && limb <= 4) {
		// Diagonal trot: front-left with back-right, the other pair opposite.
		bool front = limb <= 2;
		float a = phase + ((limb == 1 || limb == 4) ? 0.0 : PI);
		float z = front ? -leg_z : leg_z;
		float fold = max(0.0, cos(a)) * swing * 1.5;
		swing_x(p, n, vec3(0.0, 0.17, z), (front ? -fold : fold * 0.6) * smoothstep(0.21, 0.13, rest.y));
		swing_x(p, n, vec3(0.0, hip_y, z), sin(a) * swing * smoothstep(hip_y + 0.06, hip_y - 0.08, rest.y));
	} else if (limb == 5) {
		swing_y(p, n, tail, sin(TIME * 9.0 + float(seed)) * 0.5 * smoothstep(0.0, 0.1, length(rest - tail)));
	} else {
		float on = smoothstep(-0.2, -0.3, rest.z) * smoothstep(0.5, 0.6, rest.y);
		swing_y(p, n, vec3(0.0, 0.5, -0.25), gait.w * on);
	}
	p.y += abs(cos(phase)) * swing * 0.04;
}

// The features CrowdBodies.folded packed: which head of hair in two bits, and the two
// bits that frees are the sun hat and the backpack.
int unfolded(int m) {
	int which = ((m >> SHORT) & 1) + 2 * ((m >> CURLS) & 1);
	int hair = 1 << (which == 0 ? SHORT : which == 1 ? LONG : which == 2 ? BUN : CURLS);
	int more = ((m >> LONG) & 1) << HAT | ((m >> BUN) & 1) << PACK;
	return (m & ~(1 << LONG | 1 << SHORT | 1 << BUN | 1 << CURLS)) | hair | more;
}

void vertex() {
	ivec3 tag = ivec3(COLOR.rgb * 255.0 + 0.5);
	int packed = int(INSTANCE_CUSTOM.z + 0.5);
	uint seed = uint(packed & 127);
	int mask = int(INSTANCE_CUSTOM.w + 0.5);
	mask = quadruped ? mask : unfolded(mask);
	float bow = float(packed >> 7) / 15.0;
	bool phone = !quadruped && ((mask >> PHONE) & 1) == 1;
	float t = TIME + float(seed) * 1.7;
	v_rest = VERTEX;
	v_shade = COLOR.a;
	v_color = linear(pick(tag.r, seed), OUTPUT_IS_SRGB);
	v_skin = linear(pick(quadruped ? TOP : SKIN, seed), OUTPUT_IS_SRGB);
	v_iris = linear(quadruped ? vec3(0.30, 0.17, 0.09) : IRISES[mix_seed(seed, 3u) % 7u == 3u || mix_seed(seed, 3u) % 7u == 4u ? seed % 2u : mix_seed(seed, 14u) % 5u], OUTPUT_IS_SRGB);
	v_second = vec3(0.0);
	int pattern = 0;
	uint kind = mix_seed(seed, 7u) % 8u;
	if (quadruped) {
		pattern = int(kind % 5u);  // plain, bib, saddle, patches, socks
		v_second = linear(pattern == 2 ? vec3(0.21, 0.17, 0.16) : CREAM, OUTPUT_IS_SRGB);
	} else if (tag.r == TOP) {
		pattern = int(kind);  // stripes, open jacket, a print, dots, a yoke, checks, a hoodie
		vec3 other = TOPS[mix_seed(seed, 9u) % 12u];
		v_second = linear(pattern == 1 || other == pick(TOP, seed) ? CREAM : other, OUTPUT_IS_SRGB);
	}
	if (colla) {
		pattern = 0;
		v_second = linear(vec3(0.13, 0.12, 0.14), OUTPUT_IS_SRGB);
		if (tag.r == TOP || tag.r == ACCENT) {
			v_color = tag.r == TOP ? shirt : linear(vec3(0.85, 0.22, 0.16), OUTPUT_IS_SRGB);
		} else if (tag.r == BOTTOM || tag.r == SHOES) {
			v_color = linear(vec3(0.95, 0.93, 0.88), OUTPUT_IS_SRGB);
		}
	}
	bool bare_chest = bathing && roll(seed, 21u) < 0.55;
	if (bathing) {
		pattern = bare_chest ? 0 : pattern;
		if (tag.r == SHOES || (tag.r == TOP && bare_chest)) {
			v_color = linear(pick(SKIN, seed), OUTPUT_IS_SRGB);
		} else if (tag.r == BOTTOM) {
			v_color = linear(pick(TOP, seed), OUTPUT_IS_SRGB);
		}
	}
	v_what = ivec4(tag.r, pattern, tag.g, mask);
	v_hat = !quadruped && tag.b == HAT ? 1.0 : 0.0;
	uint cloth = mix_seed(seed, 27u);
	uint bottom = mix_seed(seed, 2u) % 7u;
	v_cloth = vec4(
			float(pattern == 6 || pattern == 2 ? LINEN : int(cloth % 3u)),
			float(bottom == 0u || bottom == 3u || bottom == 1u ? DENIM : TWILL),
			roll(seed, 28u) < 0.25 ? 1.0 : 0.0, roll(seed, 29u));
	// a glance about, a blink now and then, eyes on the phone or the dog
	float wander = sin(t * 0.43) * sin(t * 0.29 + 2.0);
	float stare = max(phone ? 1.0 : 0.0, bow);
	float shut = smoothstep(0.985, 0.995, sin(t * 1.9) * 0.5 + 0.5) * step(0.3, fract(t * 0.111));
	float lid = mix(mix(0.62, 1.15, roll(seed, 15u)), 0.3, stare);
	v_mood = vec4(wander * 0.5 * (1.0 - stare), -0.45 * stare, mix(lid, -0.75, shut), max(mix(-0.25, 0.95, roll(seed, 16u)), bow));
	v_open = max(bow * 0.7, roll(seed, 17u) > 0.8 ? 0.3 : 0.0);
	// a T-shirt more often than not, and some shorts: it is Barcelona
	bool sleeveless = pattern != 2 && roll(seed, 18u) < 0.6;
	bool skirt = !quadruped && ((mask >> SKIRT) & 1) == 1;
	v_cut = colla ? vec2(0.24, -9.0) : vec2(sleeveless ? 0.15 : 9.0, skirt ? 9.0 : (roll(seed, 19u) < 0.3 ? 0.39 : -9.0));
	v_cut = bathing ? vec2(-9.0, 0.52) : v_cut;
	if (tag.b != 0 && ((mask >> tag.b) & 1) == 0) {
		VERTEX = vec3(0.0);
	} else {
		vec4 gait = vec4(INSTANCE_CUSTOM.xy, bow, wander * mix(0.55, 0.15, smoothstep(0.1, 0.4, INSTANCE_CUSTOM.y)) * (1.0 - stare));
		vec3 p = VERTEX;
		vec3 n = NORMAL;
		if (quadruped) {
			pose_dog(p, n, v_rest, tag.g, gait, seed);
		} else {
			vec3 middle;
			if (tag.g >= 3 && tag.r == TOP && down_arm(p, middle) > v_cut.x) {
				p = mix(middle, p, 0.68);  // bare arms are thinner than sleeves
			} else if ((tag.g == 1 || tag.g == 2) && tag.r == BOTTOM && p.y < v_cut.y) {
				middle = vec3(sign(p.x) * 0.078, p.y, 0.0);
				p = mix(middle, p, 0.68);
			}
			shape_person(p, n, tag.r, tag.g, tag.b, seed, mask);
			if (riding) {
				pose_rider(p, n, v_rest, tag.r, tag.g, gait.x, gait.w * 0.5);
			} else if (bathing && gait.y > 0.0) {
				pose_crawl(p, n, v_rest, tag.g, gait.x);
			} else if (gait.y < -0.5) {
				pose_seated(p, n, v_rest, tag.r, tag.g, gait, mask, t);
			} else {
				pose_person(p, n, v_rest, tag.r, tag.g, tag.b, gait, mask, t);
				if (!colla && !dancing && !bathing) {
					grow(p, n, v_rest, tag.g, tag.b, seed);
				}
			}
		}
		VERTEX = p;
		NORMAL = n;
		v_seen = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	}
}

float within(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

vec3 toward(vec2 a) {
	return normalize(vec3(sin(a.x) * cos(a.y), sin(a.y), -cos(a.x) * cos(a.y)));
}

// An eyeball with its lids drawn on: skin above and below, a dark line between.
vec3 eye(vec3 p, bool srgb, out float shine) {
	vec3 way = normalize(p - vec3(sign(p.x) * eye_at.x, eye_at.yz));
	vec3 look = toward(v_mood.xy);
	float off = acos(clamp(dot(way, look), -1.0, 1.0));
	float px = max(fwidth(off), 0.001);
	vec3 col = linear(CREAM, srgb) * (1.0 - 0.2 * smoothstep(0.2, 1.1, way.y));
	float iris = quadruped ? 0.95 : 0.56;
	float hole = quadruped ? 0.62 : 0.3;
	vec3 tone = v_iris * mix(0.75, 1.7, smoothstep(0.3, -0.45, way.y - look.y));
	col = mix(col, tone * (1.0 - 0.6 * smoothstep(0.72, 1.0, off / iris)), within(off - iris, px));
	col = mix(col, vec3(0.012), within(off - hole, px));
	float spark = acos(clamp(dot(way, toward(v_mood.xy * 0.6 + vec2(-0.3, 0.36))), -1.0, 1.0));
	shine = within(spark - 0.15, px);
	col = mix(col, vec3(1.0), shine);
	float up = asin(clamp(way.y, -1.0, 1.0)) - 0.12 * way.x * sign(p.x);
	float over = up - v_mood.z;
	float under = -0.8 - 0.2 * v_mood.w + v_open * 0.3 - up;
	float lid = max(over, under);
	float line = 0.13;
	col = mix(col, vec3(0.03, 0.018, 0.015), within(-over - line, px));
	vec3 skin = v_skin * mix(0.86, 0.7, smoothstep(0.35, 0.0, over));
	col = mix(col, skin, within(-lid, px));
	shine *= 1.0 - within(-lid - line, px);
	return col;
}

// A mouth, cheeks and a chin, as the player's human has them.
vec3 mouth(vec3 col, vec3 p, float px, bool srgb) {
	vec2 q = p.xy - vec2(0.0, 0.092);
	vec3 cheek = (vec3(abs(p.x), p.yz) - vec3(0.098, 0.125, -0.13)) / 0.036;
	vec3 tip = (p - vec3(0.0, 0.15, -0.21)) / 0.034;
	float warm = max(max(exp(-dot(cheek, cheek)), 0.8 * exp(-dot(tip, tip))), 0.6 * smoothstep(0.165, 0.185, abs(p.x)));
	col *= 1.0 - warm * (srgb ? vec3(0.0, 0.15, 0.135) : vec3(0.0, 0.3, 0.27));
	if (p.z > -0.06) {
		return col;
	}
	float half_w = 0.043;
	float x = q.x / half_w;
	float arch = sqrt(max(1.0 - x * x, 0.0));
	float mid = v_mood.w * 0.02 * (x * x - 0.45);
	float low = mid - v_open * 0.045 * arch - 0.0028 * arch;
	float gap = max(max(q.y - mid - 0.0028 * arch, low - q.y), abs(q.x) - half_w);
	vec3 deep = mix(vec3(0.05, 0.012, 0.01), vec3(0.6, 0.12, 0.1), smoothstep(0.006, 0.0, q.y - low - 0.012 * v_open) * step(0.05, v_open));
	deep = mix(deep, vec3(0.9, 0.86, 0.78), smoothstep(0.1, 0.3, v_open) * step(mid - 0.009, q.y));
	return mix(col, deep, within(gap, px));
}

vec3 dress(vec3 col, vec3 p, int limb, int pattern, out bool bare) {
	bare = false;
	float mark = 0.0;
	if (limb >= 3) {
		vec3 middle;
		float s = down_arm(p, middle);
		bare = s > v_cut.x;
		col *= s > 0.375 || (s > v_cut.x - 0.014 && s < v_cut.x) ? 0.78 : 1.0;  // cuffs
	} else {
		col *= p.y < 0.712 || p.y > 1.178 ? 0.78 : 1.0;  // hem and collar
	}
	if (pattern == 1) {
		mark = smoothstep(-0.15, 0.15, sin(p.y * 118.0));
	} else if (pattern == 2) {
		mark = limb == 0 ? step(p.z, -0.03) * within(abs(p.x) - 0.036 - max(p.y - 0.9, 0.0) * 0.16, 0.002) : 0.0;
	} else if (pattern == 3) {
		vec2 q = vec2(abs(p.x), p.y - 0.985);
		mark = limb == 0 && p.z < 0.0 ? within(length(q) - 0.052, 0.002) - within(length(q + vec2(0.0, 0.016)) - 0.03, 0.002) : 0.0;
	} else if (pattern == 4) {
		vec2 g = vec2(atan(p.x, -p.z) * 7.0, p.y * 26.0);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		mark = within(length(fract(g) - 0.5) - 0.2, 0.06);
	} else if (pattern == 5) {
		mark = smoothstep(1.028, 1.034, p.y);
	} else if (pattern == 6) {
		// checks, woven: twice as strong where two bands cross
		vec2 g = vec2(limb == 0 ? p.x : atan(p.z, p.x) * 0.06, p.y) * 15.0;
		vec2 band = smoothstep(0.22, 0.28, abs(fract(g) - 0.5));
		mark = (band.x + band.y) * 0.42;
	}
	return mix(col, v_second, clamp(mark, 0.0, 1.0));
}

float marking(vec3 p, int pattern, int limb) {
	bool leg = limb >= 1 && limb <= 4;
	float blaze = step(p.z, -0.3) * step(0.55, p.y) * max(within(abs(p.x) - 0.014 - max(-0.41 - p.z, 0.0) * 0.5, 0.004), smoothstep(-0.425, -0.445, p.z));
	if (pattern == 1) {
		return max(blaze, max(smoothstep(0.02, -0.02, p.z + 0.25 + (p.y - 0.4) * 0.4) * step(p.y, 0.5), leg ? smoothstep(0.13, 0.11, p.y) : 0.0));
	} else if (pattern == 2) {
		return leg ? 0.0 : smoothstep(0.4, 0.425, p.y + 0.012 * sin(p.z * 55.0)) * smoothstep(-0.27, -0.25, p.z);
	} else if (pattern == 3) {
		return smoothstep(0.4, 0.5, sin(p.z * 15.0 + 1.0) + sin(p.x * 19.0 + p.y * 14.0));
	} else if (pattern == 4) {
		return max(blaze, leg ? smoothstep(0.17, 0.15, p.y) : limb == 5 ? smoothstep(0.62, 0.64, p.y) : 0.0);
	}
	return 0.0;
}

// Where cloth is drawn together: folds (m) at the elbows, the waist, the knees.
float folds(vec3 p, int region, int limb) {
	float ring = atan(p.z, abs(p.x) - (limb >= 3 ? 0.2 : limb > 0 ? 0.08 : 0.0));
	float there = 0.0;
	float run = p.y * 74.0 + sin(ring * 1.5 + v_cloth.w * 20.0) * 2.1;
	if (limb >= 3) {
		there = exp(-pow((p.y - elbow_y - 0.01) / 0.05, 2.0)) + 0.4 * exp(-pow((p.y - 1.08) / 0.04, 2.0));
	} else if (limb > 0) {
		there = exp(-pow((p.y - knee_y) / 0.06, 2.0)) + 0.9 * smoothstep(0.17, 0.09, p.y) + 0.7 * smoothstep(0.54, 0.64, p.y);
	} else if (region == TOP) {
		there = 0.9 * smoothstep(0.86, 0.72, p.y) + 0.35 * exp(-pow((p.y - 1.04) / 0.05, 2.0)) * smoothstep(0.05, 0.14, abs(p.x));
	}
	return there * 0.0032 * sin(run) * (0.6 + 0.4 * sin(ring * 3.0 + run * 0.3));
}

// Seams, pockets, buttons and strings. `second` is thread.
vec3 tailored(vec3 col, vec3 p, int region, int limb, int pattern, float px, inout float h) {
	float line = max(px, 0.0016);
	if (region == BOTTOM) {
		if (((v_what.w >> SKIRT) & 1) == 1) {
			return col;
		}
		vec3 thread = int(v_cloth.y) == DENIM ? col * 1.1 + vec3(0.16, 0.08, 0.01) : col * 0.72;
		float side = abs(p.x) - 0.078;
		float seam = within(abs(p.z + 0.004) - line, px) * step(0.03, side);
		float hem = v_cut.y < 0.0 ? within(abs(p.y - 0.128) - line, px) : 0.0;
		// pockets behind, and the slant of those in front
		vec2 b = vec2(abs(side - 0.004) - 0.036, abs(p.y - 0.605) - 0.036);
		float patch = p.z > 0.02 ? within(abs(max(b.x, b.y)) - line, px) : 0.0;
		float slant = p.z < -0.02 ? within(abs(side - 0.018 - (0.66 - p.y) * 0.45) - line, px) * step(0.585, p.y) : 0.0;
		float fly = p.z < 0.0 ? within(abs(p.x - 0.012) - line, px) * step(0.6, p.y) : 0.0;
		float mark = max(max(seam, hem), max(max(patch, slant), fly));
		h -= 0.0015 * mark;
		return mix(col, thread, 0.75 * mark);
	}
	if (limb != 0) {
		return col;
	}
	float mark = 0.0;
	if (pattern == 6) {
		// a shirt: its placket, and buttons
		float d = length(vec2(p.x, mod(p.y, 0.062) - 0.031));
		mark = p.z < 0.0 ? within(abs(abs(p.x) - 0.016) - line, px) * 0.35 : 0.0;
		col = p.z < 0.0 ? mix(col, vec3(0.92, 0.9, 0.84), within(d - 0.0065, px)) : col;
	} else if (pattern == 7) {
		// a hoodie: one big pocket, and two strings
		vec2 q = vec2(abs(p.x), p.y - 0.79);
		float pocket = max(q.x - 0.105 + max(q.y, 0.0) * 0.55, abs(q.y) - 0.055);
		mark = p.z < 0.0 ? within(abs(pocket) - line, px) * 0.6 : 0.0;
		float cord = p.z < 0.0 ? within(abs(q.x - 0.032) - 0.0045, px) * step(1.06, p.y) * step(p.y, 1.19) : 0.0;
		col = mix(col, vec3(0.9, 0.88, 0.82), cord);
		h += 0.004 * within(pocket, 0.006);
	} else if (pattern == 0 || pattern == 4) {
		// a breast pocket on some
		vec2 b = abs(p.xy - vec2(0.062, 1.0)) - vec2(0.03, 0.034);
		mark = p.z < 0.0 && v_cloth.w < 0.5 ? within(abs(max(b.x, b.y)) - line, px) * 0.5 : 0.0;
	}
	h -= 0.0012 * mark;
	return col * (1.0 - 0.45 * mark);
}

void fragment() {
	vec3 p = v_rest;
	int region = v_what.x;
	vec3 col = v_color;
	float shine = 0.0;
	float px = max(length(vec2(dFdx(p.x), dFdy(p.x))) + length(vec2(dFdx(p.y), dFdy(p.y))), 1e-5) * 0.5;
	ROUGHNESS = 0.8;
	float h = 0.0;
	bool close = px < 0.012;  // farther off none of this shows
	if (region == EYES) {
		col = eye(p, OUTPUT_IS_SRGB, shine);
		ROUGHNESS = 0.3;
	} else if (quadruped) {
		if (region == TOP) {
			col = mix(col, v_second, marking(p, v_what.y, v_what.z));
		}
	} else if (region == TOP) {
		bool bare;
		col = dress(col, p, v_what.z, v_what.y, bare);
		vec3 middle;
		vec2 q = v_what.z == 0 ? vec2(atan(p.x, -p.z) * 0.13, p.y) : vec2(atan(p.z, p.x) * 0.045, down_arm(p, middle));
		if (close && !bare && !bathing) {
			col *= 1.0 + weave(q, int(v_cloth.x), px);
			h = folds(p, region, v_what.z);
			col = tailored(col, p, region, v_what.z, v_what.y, px, h);
		}
		col = bare ? v_skin : col;
		if (colla && v_what.z == 0) {
			col = mix(col, v_second, within(abs(p.y - 0.77) - 0.075, 0.002));  // the sash
		}
	} else if (region == BOTTOM) {
		bool leg = v_what.z == 1 || v_what.z == 2;
		col *= leg && v_cut.y < 1.0 && (p.y < 0.115 || (v_cut.y > 0.0 && p.y < v_cut.y + 0.02)) ? 1.18 : 1.0;  // turned up
		if (leg && p.y < v_cut.y) {
			col = v_skin;
		} else if (close && !bathing) {
			bool skirt = ((v_what.w >> SKIRT) & 1) == 1;
			float side = skirt ? p.x : abs(p.x) - 0.078;
			col *= 1.0 + weave(vec2(atan(side, -p.z) * (skirt ? 0.14 : 0.06), p.y), int(v_cloth.y), px);
			// worn paler over the knees
			col *= int(v_cloth.y) == DENIM && leg && p.z < 0.0 ? 1.0 + 0.3 * exp(-pow((p.y - 0.43) / 0.13, 2.0)) * exp(-side * side / 0.0012) : 1.0;
			h = folds(p, region, v_what.z);
			col = tailored(col, p, region, v_what.z, v_what.y, px, h);
		}
	} else if (region == ACCENT && v_hat > 0.5) {
		// straw, plaited in rings, and a band in the accent's color
		vec3 f = p - vec3(0.0, neck_y + 0.322, 0.0);
		float up = f.y + 0.1 * f.z;
		float r = length(f.xz);
		float band = within(abs(up - 0.026) - 0.016, px) * step(r, 0.212);
		float plait = (1.0 - smoothstep(0.002, 0.007, px)) * sin((r < 0.212 ? up : r) * 480.0) * (0.7 + 0.3 * sin(atan(f.x, f.z) * 60.0));
		col = mix(linear(STRAW, OUTPUT_IS_SRGB) * (1.0 + 0.1 * plait), col * 0.6, band);
	} else if (region == SKIN && v_what.z == 0) {
		vec3 f = p - vec3(0.0, neck_y, -0.006);
		if (close && v_cloth.z > 0.5 && f.z < 0.0) {
			vec2 g = f.xy * 88.0;
			vec2 cell = floor(g);
			float dot_ = length(fract(g) - 0.3 - 0.4 * vec2(hash2(cell), hash2(cell + 7.0)));
			float where = exp(-pow((f.y - 0.137) / 0.024, 2.0)) * smoothstep(0.125, 0.08, abs(f.x));
			col *= 1.0 - 0.3 * where * step(0.45, hash2(cell + 3.0)) * within(dot_ - 0.17, px * 88.0) * vec3(0.5, 0.9, 1.0);
		}
		col = mouth(col, f, px, OUTPUT_IS_SRGB);
		ROUGHNESS = 0.62;
	} else if (region == SHOES) {
		float lace = p.z < -0.01 && p.z > -0.105 && p.y > 0.05 ? within(abs(fract(p.z * 46.0) - 0.5) * 0.0217 - 0.0035, px) * within(abs(abs(p.x) - 0.078) - 0.021, px) : 0.0;
		col = mix(col, linear(CREAM, OUTPUT_IS_SRGB) * 0.95, lace);
		col = p.y < 0.026 ? linear(CREAM, OUTPUT_IS_SRGB) * 0.9 * (1.0 - 0.3 * within(abs(p.y - 0.018) - 0.0015, px)) : col;
	} else if (region == HAIR) {
		col *= mix(0.78, 1.08, smoothstep(neck_y, neck_y + 0.42, p.y));
		col = close ? locks(col, p - vec3(0.0, neck_y + 0.2, 0.01), px, v_cloth.w, h) : col;
		ROUGHNESS = 0.6;
	}
	NORMAL = raised(NORMAL, v_seen, h);
	// hollows go warm, not grey
	// (past an edge, antialiasing extrapolates it below 0: pow of that is green)
	float shade = clamp(v_shade, 0.0, 1.0);
	if (region == BOTTOM && ((v_what.w >> SKIRT) & 1) == 0) {
		// one pair of trousers again: dark only where the legs meet
		float crease = 1.0 - 0.3 * exp(-p.x * p.x / 0.0004) * smoothstep(0.66, 0.58, p.y);
		shade = mix(shade, crease, smoothstep(0.4, 0.52, p.y));
	}
	ALBEDO = col * vec3(pow(shade, 0.72), shade, pow(shade, 1.06));
	RIM = 0.2;
	RIM_TINT = 0.7;
	SPECULAR = 0.35;
	EMISSION = GLOW * (region == SCREEN ? 0.6 : 0.0) + vec3(0.35) * shine;
}
