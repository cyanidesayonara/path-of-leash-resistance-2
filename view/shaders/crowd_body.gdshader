shader_type spatial;
// A crowd person or NPC dog (docs/specs/people.md, How they look): one mesh
// for the whole crowd, posed and dressed per instance. Vertex COLOR tags
// each part: r = region (what color it wears), g = limb (what swings),
// b = feature (shown only when the instance's mask has that bit).
// INSTANCE_CUSTOM: x = gait phase (rad), y = swing (rad), z = outfit seed,
// w = feature mask.

uniform bool quadruped = false;
uniform float hip_y = 0.9;
uniform float shoulder_y = 1.4;
uniform float elbow_y = 1.12;
uniform float knee_y = 0.51;
uniform float leg_front_z = -0.2;
uniform float tail_z = 0.34;

// sRGB palettes; the seed picks one of each.
const vec3 TOPS[10] = vec3[10](
	vec3(0.78, 0.36, 0.26), vec3(0.24, 0.35, 0.47), vec3(0.93, 0.90, 0.83),
	vec3(0.30, 0.45, 0.35), vec3(0.55, 0.38, 0.55), vec3(0.85, 0.67, 0.25),
	vec3(0.16, 0.17, 0.20), vec3(0.62, 0.70, 0.78), vec3(0.70, 0.28, 0.34),
	vec3(0.46, 0.40, 0.33));
const vec3 BOTTOMS[6] = vec3[6](
	vec3(0.17, 0.22, 0.33), vec3(0.15, 0.15, 0.16), vec3(0.50, 0.45, 0.36),
	vec3(0.33, 0.38, 0.46), vec3(0.42, 0.30, 0.24), vec3(0.60, 0.58, 0.55));
const vec3 SKINS[6] = vec3[6](
	vec3(0.96, 0.80, 0.68), vec3(0.88, 0.69, 0.55), vec3(0.76, 0.57, 0.42),
	vec3(0.58, 0.40, 0.29), vec3(0.42, 0.29, 0.21), vec3(0.93, 0.75, 0.62));
const vec3 HAIRS[6] = vec3[6](
	vec3(0.16, 0.11, 0.08), vec3(0.32, 0.21, 0.13), vec3(0.08, 0.07, 0.07),
	vec3(0.66, 0.52, 0.33), vec3(0.72, 0.70, 0.68), vec3(0.50, 0.24, 0.14));
const vec3 SHOES[4] = vec3[4](
	vec3(0.93, 0.92, 0.89), vec3(0.12, 0.12, 0.13), vec3(0.40, 0.27, 0.18),
	vec3(0.55, 0.58, 0.62));
const vec3 ACCENTS[6] = vec3[6](
	vec3(0.80, 0.72, 0.55), vec3(0.20, 0.30, 0.55), vec3(0.72, 0.20, 0.18),
	vec3(0.25, 0.25, 0.27), vec3(0.85, 0.62, 0.20), vec3(0.35, 0.50, 0.40));
const vec3 COATS[7] = vec3[7](
	vec3(0.79, 0.49, 0.24), vec3(0.24, 0.22, 0.21), vec3(0.95, 0.94, 0.91),
	vec3(0.72, 0.33, 0.18), vec3(0.78, 0.68, 0.52), vec3(0.45, 0.32, 0.22),
	vec3(0.55, 0.55, 0.56));
const vec3 SCREEN = vec3(0.80, 0.90, 1.0);

varying vec3 v_color;
varying float v_glow;
varying vec3 v_rest;  // the point on the unposed body
varying flat int v_pattern;  // 0 plain, else this part's marking
varying flat vec3 v_second;

uint mix_seed(uint s, uint k) {
	uint h = (s + 1u) * 2654435761u ^ (k * 40503u);
	h ^= h >> 15u;
	h *= 2246822519u;
	h ^= h >> 13u;
	return h;
}

// The web renderer (`srgb`) takes colors as they are.
vec3 linear(vec3 c, bool srgb) {
	return srgb ? c : pow(c, vec3(2.2));
}

vec3 pick(int region, uint seed) {
	if (quadruped) {
		vec3 coat = COATS[mix_seed(seed, 1u) % 7u];
		if (region == 6) return mix(coat, vec3(0.95, 0.93, 0.89), float(mix_seed(seed, 8u) % 2u));  // paws
		if (region == 1) return coat * 0.62;  // ears and tail tip, darker
		if (region == 3) return vec3(0.08, 0.07, 0.07);  // nose and eyes
		if (region == 5) return ACCENTS[mix_seed(seed, 6u) % 6u];  // collar
		return coat;
	}
	if (region == 0) return TOPS[mix_seed(seed, 1u) % 10u];
	if (region == 1) return BOTTOMS[mix_seed(seed, 2u) % 6u];
	if (region == 2) return SKINS[mix_seed(seed, 3u) % 6u];
	if (region == 3) return HAIRS[mix_seed(seed, 4u) % 6u];
	if (region == 4) return SHOES[mix_seed(seed, 5u) % 4u];
	if (region == 5) return ACCENTS[mix_seed(seed, 6u) % 6u];
	if (region == 7) return SCREEN;
	if (region == 8) return vec3(0.10, 0.08, 0.08);  // eyes and mouth
	return vec3(1.0, 0.0, 1.0);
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

void vertex() {
	int region = int(COLOR.r * 255.0 + 0.5);
	int limb = int(COLOR.g * 255.0 + 0.5);
	int feature = int(COLOR.b * 255.0 + 0.5);
	float phase = INSTANCE_CUSTOM.x;
	float swing = INSTANCE_CUSTOM.y;
	uint seed = uint(INSTANCE_CUSTOM.z + 0.5);
	int mask = int(INSTANCE_CUSTOM.w + 0.5);
	bool shown = feature == 0 || ((mask >> feature) & 1) == 1;
	// A skirt shows skin below the knee; trousers cover it.
	if (region == 6) {
		region = ((mask >> 1) & 1) == 1 ? 2 : 1;
	}
	v_color = linear(pick(region, seed), OUTPUT_IS_SRGB);
	v_rest = VERTEX;
	v_pattern = 0;
	v_second = vec3(0.0);
	uint roll = mix_seed(seed, 7u) % 8u;
	if (quadruped && region == 0) {
		v_pattern = int(roll % 4u);  // plain, bib, saddle, patches
		v_second = linear(v_pattern == 2 ? vec3(0.17, 0.14, 0.13) : vec3(0.95, 0.93, 0.89), OUTPUT_IS_SRGB);
	} else if (!quadruped && region == 0 && roll < 3u) {
		v_pattern = roll == 0u ? 4 : 5;  // a striped shirt; a shirt under a jacket
		v_second = linear(roll == 0u ? vec3(0.95, 0.93, 0.88) : TOPS[mix_seed(seed, 9u) % 10u], OUTPUT_IS_SRGB);
	}
	v_glow = region == 7 ? 1.0 : 0.0;
	if (!shown) {
		VERTEX = vec3(0.0);
	} else if (quadruped) {
		// Diagonal trot: front-left with back-right, the other pair opposite.
		if (limb >= 1 && limb <= 4) {
			bool front = limb <= 2;
			float a = sin(phase + ((limb == 1 || limb == 4) ? 0.0 : PI)) * swing;
			vec3 pivot = vec3(0.0, hip_y, front ? leg_front_z : -leg_front_z);
			VERTEX = about_x(a) * (VERTEX - pivot) + pivot;
			NORMAL = about_x(a) * NORMAL;
		} else if (limb == 5) {
			vec3 pivot = vec3(0.0, hip_y + 0.16, tail_z);
			float wag = sin(TIME * 9.0 + float(seed)) * 0.5;
			VERTEX = about_y(wag) * (VERTEX - pivot) + pivot;
			NORMAL = about_y(wag) * NORMAL;
		}
		VERTEX.y += abs(cos(phase)) * swing * 0.05;
	} else {
		bool phone = ((mask >> 5) & 1) == 1;
		if (limb == 1 || limb == 2) {
			float s = sin(phase + (limb == 2 ? PI : 0.0));
			float a = s * swing;
			// The leg swinging forward lifts its foot: the knee folds as it
			// comes through, which gives the stride its weight.
			if (VERTEX.y < knee_y) {
				float fold = max(0.0, cos(phase + (limb == 2 ? PI : 0.0))) * swing * 1.6;
				vec3 knee = vec3(0.0, knee_y, 0.0);
				VERTEX = about_x(-fold) * (VERTEX - knee) + knee;
				NORMAL = about_x(-fold) * NORMAL;
			}
			vec3 pivot = vec3(0.0, hip_y, 0.0);
			VERTEX = about_x(a) * (VERTEX - pivot) + pivot;
			NORMAL = about_x(a) * NORMAL;
		} else if (limb == 3 || limb == 4 || limb == 6 || limb == 7) {
			// Arms swing against the leg on their side, elbows a little bent;
			// a phone arm holds the phone up at the chest.
			bool right = limb == 4 || limb == 7;
			float a = sin(phase + (right ? 0.0 : PI)) * swing * 0.75;
			float bend = 0.15 + swing * 0.35;
			if (right && phone) {
				a = 0.3;
				bend = 1.35;
			}
			if (limb >= 6) {
				vec3 elbow = vec3(0.0, elbow_y, 0.0);
				VERTEX = about_x(bend) * (VERTEX - elbow) + elbow;
				NORMAL = about_x(bend) * NORMAL;
			}
			vec3 pivot = vec3(0.0, shoulder_y, 0.0);
			VERTEX = about_x(a) * (VERTEX - pivot) + pivot;
			NORMAL = about_x(a) * NORMAL;
		}
		VERTEX.y += abs(cos(phase)) * swing * 0.06;
		// Bent over a dog, the free hand held out to her (CrowdView, bits 7 up).
		float bow = float(mask >> 7) / 15.0;
		if (bow > 0.0 && limb != 1 && limb != 2) {
			// the waist folds over a hand's breadth; arms go with the chest
			float with = limb == 0 ? smoothstep(hip_y - 0.05, hip_y + 0.2, VERTEX.y) : 1.0;
			if (limb == 3 || limb == 6) {
				vec3 joint = vec3(0.0, shoulder_y, 0.0);
				VERTEX = about_x(bow * 0.9) * (VERTEX - joint) + joint;
				NORMAL = about_x(bow * 0.9) * NORMAL;
			}
			vec3 pivot = vec3(0.0, hip_y, 0.0);
			VERTEX = about_x(-bow * 0.7 * with) * (VERTEX - pivot) + pivot;
			NORMAL = about_x(-bow * 0.7 * with) * NORMAL;
		}
		// Phone people look down at it.
		if (phone && VERTEX.y > shoulder_y + 0.08 && limb == 0) {
			vec3 pivot = vec3(0.0, shoulder_y + 0.08, 0.0);
			VERTEX = about_x(-0.22) * (VERTEX - pivot) + pivot;
		}
	}
}

void fragment() {
	float mark = 0.0;
	vec3 p = v_rest;
	if (v_pattern == 1) {
		mark = max(smoothstep(0.33, 0.29, p.y) * step(-0.36, p.z),
				smoothstep(-0.44, -0.47, p.z) + smoothstep(0.022, 0.014, abs(p.x)) * step(p.z, -0.38));
	} else if (v_pattern == 2) {
		mark = smoothstep(0.42, 0.45, p.y + 0.01 * sin(p.z * 60.0)) * step(-0.27, p.z);
	} else if (v_pattern == 3) {
		mark = smoothstep(0.35, 0.5, sin(p.z * 15.0 + 1.0) + sin(p.x * 19.0 + p.y * 14.0));
	} else if (v_pattern == 4) {
		mark = smoothstep(-0.12, 0.12, sin(p.y * 105.0));
	} else if (v_pattern == 5) {
		mark = step(p.z, -0.05) * smoothstep(0.052, 0.047, abs(p.x) - max(p.y - 1.3, 0.0) * 0.2);
	}
	ALBEDO = mix(v_color, v_second, clamp(mark, 0.0, 1.0));
	ROUGHNESS = 0.82;
	EMISSION = SCREEN * v_glow * 0.6;
}
