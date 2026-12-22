shader_type spatial;
// Fur (docs/specs/dog-body.md): SkinMesh lays thin shells over a skin, and
// this cuts each into strands that thin out toward the tip. COLOR.rgb is
// the coat (sRGB), 1 - COLOR.a how far out the shell is (0 the skin itself),
// UV and UV2.x the place on the skin a strand grows from. Shells cast no
// shadow of their own: the skin's is enough.

uniform float strand = 0.0026;  // m between hairs
uniform float clump = 0.013;  // m, a lock of them
uniform float pepper = 0.12;  // how unlike each other the hairs are
uniform float rim = 0.0;  // keeps a dark coat's outline on dark ground

varying vec3 v_root;
varying float v_out;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float smooth_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0)), f.x), f.y),
		f.z);
}

void vertex() {
	v_root = vec3(UV, UV2.x);
	v_out = 1.0 - COLOR.a;
	if (IN_SHADOW_PASS && v_out > 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 coat = max(COLOR.rgb, vec3(0.0));
	if (!OUTPUT_IS_SRGB) {  // the web renderer takes colors as they are
		coat = pow(coat, vec3(2.2));
	}
	float shade = 1.0;
	vec3 q = v_root / strand + 200.0;
	float pixel = length(fwidth(q));  // hairs per pixel: far off, only locks
	if (v_out > 0.001) {
		vec3 cell = floor(q);
		float seed = hash(cell);
		float lock = smooth_noise(v_root / clump + 90.0);
		float tall = mix(0.25, 1.0, smoothstep(0.15, 0.8, lock)) * mix(0.7, 1.0, seed);
		if (pixel > 1.1) {
			if (v_out > mix(0.15, 0.85, lock)) {
				discard;
			}
		} else {
			vec3 middle = 0.5 + 0.3 * (vec3(seed, hash(cell + 7.0), hash(cell + 13.0)) - 0.5);
			float thick = 0.66 * sqrt(max(1.0 - v_out / tall, 0.0));
			if (v_out > tall || distance(fract(q), middle) > thick) {
				discard;
			}
		}
		shade = mix(0.7, 1.12, v_out) * mix(1.0 + pepper * (2.0 * seed - 1.0), 1.0, clamp(pixel - 0.3, 0.0, 1.0));
	} else if (UV2.y > 0.0) {
		shade = 0.7;  // the skin is seen between the hairs
	}
	ALBEDO = coat * shade;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	RIM = rim;
	RIM_TINT = 0.6;
}
