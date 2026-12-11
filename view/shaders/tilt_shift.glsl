#[compute]
#version 450

// The tilt-shift lens's passes (view/tilt_shift_effect.gd), by `mode`:
// 0 halves the picture, 1 blurs the half along `dir` by each pixel's
// weight (TiltShiftLens.weight), 2 lays the blurred half over the picture
// where the weight calls for it. A pixel of weight 0 is never touched.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D src;
layout(rgba16f, set = 0, binding = 1) uniform restrict image2D dst;
layout(set = 0, binding = 2) uniform sampler2D depth_tex;

layout(push_constant, std430) uniform Params {
	// The inverse projection's z and w rows at depth and 1: view z is
	// -(a * d + b) / (c * d + e).
	vec4 inv_z;
	vec2 size;
	vec2 dir;
	float inv_e;
	float focus_y;
	float band_half;
	float falloff;
	float near;
	float far;
	float depth_front;
	float depth_back;
	float in_band_depth;
	float max_px;
	float strength;
	float mode;
} p;

// Over this many pixels of blur (full resolution) the blurred half
// replaces the picture outright; under it, the two are mixed.
const float MIX_PX = 2.0;

float view_depth(float d) {
	return -(p.inv_z.x * d + p.inv_z.y) / (p.inv_z.z * d + p.inv_e);
}

float weight(float ndc_y, float depth) {
	float t = clamp((abs(ndc_y - p.focus_y) - p.band_half) / p.falloff, 0.0, 1.0);
	float band = t * t * (3.0 - 2.0 * t);
	float dz = 0.0;
	if (depth < p.near) {
		dz = clamp((p.near - depth) / (p.near * p.depth_front), 0.0, 1.0);
	} else if (depth > p.far) {
		dz = clamp((depth - p.far) / (p.far * p.depth_back), 0.0, 1.0);
	}
	return max(band, p.in_band_depth * dz) * p.strength;
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = ivec2(p.size);
	if (px.x >= size.x || px.y >= size.y) {
		return;
	}
	vec2 uv = (vec2(px) + 0.5) / p.size;
	if (p.mode < 0.5) {
		// One linear read at a half texel's center averages its four.
		imageStore(dst, px, textureLod(src, uv, 0.0));
		return;
	}
	float r = weight(1.0 - 2.0 * uv.y, view_depth(textureLod(depth_tex, uv, 0.0).r)) * p.max_px;
	if (p.mode > 1.5) {
		if (r <= 0.0) {
			return;
		}
		vec4 c = imageLoad(dst, px);
		imageStore(dst, px, mix(c, textureLod(src, uv, 0.0), clamp(r / MIX_PX, 0.0, 1.0)));
		return;
	}
	vec4 c = textureLod(src, uv, 0.0);
	if (r < 0.5) {
		imageStore(dst, px, c);
		return;
	}
	// Gaussian taps in pairs: one linear read between texels i and i + 1
	// weighs both, so the blur costs half the reads.
	int n = int(ceil(r));
	float sigma = max(r * 0.5, 0.5);
	float k = 1.0 / (2.0 * sigma * sigma);
	vec2 step_uv = p.dir / p.size;
	vec4 sum = c;
	float wsum = 1.0;
	for (int i = 1; i <= n; i += 2) {
		float g1 = exp(-float(i * i) * k);
		float g2 = exp(-float((i + 1) * (i + 1)) * k);
		float g = g1 + g2;
		float o = float(i) + g2 / g;
		sum += (textureLod(src, uv + step_uv * o, 0.0) + textureLod(src, uv - step_uv * o, 0.0)) * g;
		wsum += 2.0 * g;
	}
	imageStore(dst, px, sum / wsum);
}
