shader_type spatial;
// Fur (docs/specs/dog-body.md): thin shells over a skin, each cut into strands that taper
// toward the tip. COLOR.rgb is the coat (sRGB); UV and UV2.x the place on the skin a strand
// grows from and UV2.y how long it is there (m). A sculpt's shells (SkinMesh.fleece) are
// copies of its skin, `points` each, and are combed out here along TANGENT; a loft's are
// laid out already and 1 - COLOR.a says how far out each is. Shells cast no shadow of
// their own: the skin's is enough.

uniform float strand = 0.0021;  // m between hairs
uniform float clump = 0.011;  // m, a lock of them
uniform float pepper = 0.12;  // how unlike each other the hairs are
uniform float rim = 0.0;  // keeps a dark coat's outline on dark ground
uniform float lift = 0.0;  // raises a dark coat so it still reads in shade and at night
uniform int points = 0;
uniform int shells = 0;

varying vec3 v_root;
varying float v_out;
varying float v_tall;
varying vec3 v_comb;
varying vec3 v_lie;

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
	v_tall = UV2.y;
	v_out = 1.0 - COLOR.a;
	v_comb = vec3(0.0, 0.0, 1.0);
	v_lie = points > 0 ? CUSTOM0.xyz * 0.55 : vec3(0.0);
	if (points > 0) {
		v_out = float(VERTEX_ID / points) / float(max(shells, 1));
		vec3 lie = TANGENT - NORMAL * dot(TANGENT, NORMAL);
		// locks lean a little apart, and every hair bends over as it gets longer
		float lean = smooth_noise(v_root / clump + 40.0) - 0.5;
		lie += cross(NORMAL, TANGENT) * lean * 0.7;
		VERTEX += (NORMAL * v_out * 0.72 + lie * v_out * sqrt(v_out) * 0.95) * v_tall;
		NORMAL = normalize(NORMAL + lie * 0.3 * v_out);
		v_comb = normalize((MODELVIEW_NORMAL_MATRIX * (lie + NORMAL * 0.35)).xyz + vec3(1e-5));
	}
	if (IN_SHADOW_PASS && v_out > 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 srgb = max(COLOR.rgb, vec3(0.0));
	float luma = dot(srgb, vec3(0.299, 0.587, 0.114));
	float dark_w = 1.0 - smoothstep(0.16, 0.55, luma);
	srgb += vec3(0.11, 0.105, 0.10) * lift * dark_w;
	vec3 coat = srgb;
	if (!OUTPUT_IS_SRGB) {  // the web renderer takes colors as they are
		coat = pow(coat, vec3(2.2));
	}
	float shade = 1.0;
	vec3 q = v_root / strand + 200.0;
	// hairs per pixel, the same seen along the skin as down on it: far off, only locks
	float pixel = 2.0 * sqrt(length(dFdx(q)) * length(dFdy(q)));
	float far = smoothstep(0.7, 1.3, pixel);
	float downy = smoothstep(0.009, 0.005, v_tall);  // a short coat lies close, like velvet
	// locks are streaks along the hair: the same noise, run together that way
	vec3 at = v_root / (clump * 0.62) + 90.0;
	float fine = smooth_noise(at);
	float lock = (fine + smooth_noise(at + v_lie * 1.5) + smooth_noise(at - v_lie * 1.5)) / 3.0;
	lock = clamp(0.5 + (lock - 0.5) * 1.45, 0.0, 1.0);
	if (v_out > 0.001) {
		vec3 cell = floor(q);
		float seed = hash(cell);
		float even = mix(0.3, 0.68, downy);
		float tall = mix(even, 1.0, smoothstep(0.12, 0.78, mix(lock, fine, 0.35))) * mix(0.72, 1.0, seed);
		if (far > 0.5) {
			if (v_out > mix(mix(0.4, 0.95, lock), 1.0, downy)) {
				discard;
			}
		} else {
			vec3 middle = 0.5 + 0.3 * (vec3(seed, hash(cell + 7.0), hash(cell + 13.0)) - 0.5);
			float thick = 0.68 * sqrt(max(1.0 - v_out / tall, 0.0));
			vec3 off = fract(q) - middle;
			off -= v_lie * dot(off, v_lie) * 1.7;  // longer the way it lies
			if (v_out > tall || length(off) > thick) {
				discard;
			}
		}
		// dark at the root where no light gets in, pale and a little warm at the tip
		shade = mix(mix(0.66, 0.9, downy), 1.1, v_out);
		shade = mix(shade, mix(0.86, 1.06, v_out), 0.6 * far);  // a far coat is not spotted
		shade *= mix(1.0 + pepper * (2.0 * seed - 1.0), 1.0, far);
		shade *= 1.0 + 0.14 * (lock - 0.5) * (1.0 - downy);
	} else if (v_tall > 0.0) {
		shade = mix(mix(0.55, 0.84, downy), 1.0, far * downy);  // the skin between the hairs
	}
	shade = mix(shade, max(shade, 0.85), lift * dark_w);
	ALBEDO = coat * shade;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3 * v_out;
	RIM = rim;
	RIM_TINT = 0.6;
	// light comes through the ends of the hair from behind
	BACKLIGHT = coat * 0.35 * v_out;
	float edge = pow(clamp(1.0 - abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	if (points > 0) {
		// each hair is a cylinder: it shines across itself, not along
		vec3 over = NORMAL - v_comb * dot(NORMAL, v_comb) * 0.6;
		NORMAL = normalize(over + VIEW * 0.12 * v_out);
	}
	if (rim > 0.0) {
		vec3 rim_col = mix(vec3(0.72, 0.76, 0.84), max(srgb, vec3(0.36)), 0.35);
		vec3 glow = rim_col * edge * rim * (0.48 + 0.22 * v_out) + srgb * lift * dark_w * 0.12;
		if (!OUTPUT_IS_SRGB) {
			glow = pow(max(glow, vec3(0.0)), vec3(2.2));
		}
		EMISSION = glow;
	}
}
