// A street in the rain (docs/specs/weather.md, Rain): stone darkens and
// shines, and water stands where the ground dips. `wet` is 0 on a dry day.

global uniform float wet;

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

// How much water stands at `at` (world x and z), 0 to 1.
float puddle(vec2 at) {
	float dips = wet_noise(at * 0.31) * 0.68 + wet_noise(at * 0.97 + 7.3) * 0.32;
	return smoothstep(0.665, 0.69, dips) * smoothstep(0.55, 1.0, wet);
}

// `facing` is how straight down the eye looks: flat water seen low takes the
// sky, which is what makes a puddle a puddle.
void rain_on(vec2 at, float facing, inout vec3 col, inout float rough, inout float shine) {
	if (wet <= 0.001) {
		return;
	}
	float pool = puddle(at);
	float sky = mix(0.6, 0.12, clamp(facing, 0.0, 1.0));
	col *= mix(1.0, 0.52, wet);
	col = mix(col, mix(col * 0.55, PUDDLE_SKY, sky), pool);
	rough = mix(rough, mix(0.55, 0.05, pool), wet);
	shine = mix(shine, mix(0.3, 0.6, pool), wet);
}
