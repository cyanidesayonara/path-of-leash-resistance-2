// A street in the rain (docs/specs/weather.md, Rain): stone darkens and
// shines, and water stands where the ground dips. `wet` is 0 on a dry day.

global uniform float wet;
// How dark the shadow of a cloud is, 0 to 1: on a fine day they drift over the
// streets (docs/specs/weather.md, Clouds).
global uniform float cloud_shade;

const vec2 CLOUD_WIND = vec2(2.3, 0.9); // m/s
const vec3 CLOUD_BLUE = vec3(0.36, 0.44, 0.62); // linear: what the sky still lights

const vec3 PUDDLE_SKY = vec3(0.4, 0.45, 0.51);  // linear, CloudLight's

float wet_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wet_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(wet_hash(i), wet_hash(i + vec2(1.0, 0.0)), f.x);
	float b = mix(wet_hash(i + vec2(0.0, 1.0)), wet_hash(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

// The light left at `at` (world x and z) with the clouds as they are.
vec3 cloud_light(vec2 at) {
	if (cloud_shade <= 0.001) {
		return vec3(1.0);
	}
	vec2 p = (at - CLOUD_WIND * TIME) / 46.0;
	float cloud = wet_noise(p) * 0.7 + wet_noise(p * 2.7 + 3.1) * 0.3;
	return mix(vec3(1.0), CLOUD_BLUE, smoothstep(0.48, 0.66, cloud) * cloud_shade);
}

// How much water stands at `at` (world x and z), 0 to 1. `soaks` is how much of
// it the ground takes in: 0 for stone, 1 for earth, which keeps small muddy
// ones with soft edges.
float puddle(vec2 at, float soaks) {
	float dips = wet_noise(at * 0.31) * 0.68 + wet_noise(at * 0.97 + 7.3) * 0.32;
	float brim = 0.665 + 0.09 * soaks;
	float shallow = 1.0 - 0.45 * soaks;
	return smoothstep(brim, brim + 0.025 + 0.05 * soaks, dips) * shallow * smoothstep(0.55, 1.0, wet);
}

// The weather on the ground. `facing` is how straight down the eye looks: flat water seen low takes the
// sky, which is what makes a puddle a puddle.
void rain_on_soil(float soaks, vec2 at, float facing, inout vec3 col, inout float rough, inout float shine) {
	col *= cloud_light(at);
	if (wet <= 0.001) {
		return;
	}
	float pool = puddle(at, soaks);
	float sky = mix(0.6, 0.12, clamp(facing, 0.0, 1.0));
	col *= mix(1.0, 0.52, wet);
	col = mix(col, mix(col * 0.55, PUDDLE_SKY, sky), pool);
	rough = mix(rough, mix(0.55, 0.05, pool), wet);
	shine = mix(shine, mix(0.3, 0.6, pool), wet);
}

void rain_on(vec2 at, float facing, inout vec3 col, inout float rough, inout float shine) {
	rain_on_soil(0.0, at, facing, col, rough, shine);
}
