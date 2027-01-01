shader_type spatial;
render_mode cull_back;
// Paint on a wall (docs/specs/barri-style.md, Street art): matt, faded, and
// worn off in patches. Cut out, not blended, so it fades away with its
// building when the camera looks through that (OcclusionFader).
// INSTANCE_CUSTOM: which picture, whether it is a
// mural (1) or a sprayed piece (0), and whether it is a pasted bill (1).
uniform sampler2D pieces : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D murals : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

uniform sampler2D bills : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

const vec2 BILL_CELLS = vec2(4.0, 3.0);
const vec2 PIECE_CELLS = vec2(6.0, 6.0);
const vec2 MURAL_CELLS = vec2(5.0, 2.0);

varying flat vec3 v_what;
varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + 1.0), f.x), f.y);
}

void vertex() {
	v_what = INSTANCE_CUSTOM.xyz;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool mural = v_what.y > 0.5;
	bool bill = v_what.z > 0.5;
	vec2 cells = bill ? BILL_CELLS : (mural ? MURAL_CELLS : PIECE_CELLS);
	float n = floor(v_what.x + 0.5);
	vec2 cell = vec2(mod(n, cells.x), floor(n / cells.x));
	vec2 at = (cell + clamp(UV, 0.004, 0.996)) / cells;
	vec2 dx = dFdx(UV) / cells;
	vec2 dy = dFdy(UV) / cells;
	vec4 art = mural ? textureGrad(murals, at, dx, dy) : textureGrad(pieces, at, dx, dy);
	if (bill) {
		art = textureGrad(bills, at, dx, dy);
	}
	vec2 q = vec2(v_world.x + v_world.z, v_world.y);
	float worn = noise(q * 0.8) * 0.6 + noise(q * 3.1 + 7.0) * 0.28 + noise(q * 11.0) * 0.12;
	// a brushed edge, not a ruled one
	vec2 rim = min(UV, 1.0 - UV) * (mural ? vec2(8.0, 6.0) : vec2(9.0));
	float edge = smoothstep(0.0, 0.05, min(rim.x, rim.y) - noise(q * 3.0) * 0.1);
	// paper tears at a corner
	edge = bill ? step(0.07, min(rim.x + rim.y, 1.0) * noise(q * 2.3 + 11.0)) : edge;
	ALBEDO = art.rgb * (0.74 + 0.22 * noise(q * 0.7 + 4.0));
	// writing ALPHA would undo the fade, which is in it already
	float whole = bill ? 1.0 - smoothstep(0.66, 0.68, worn) : 1.0 - smoothstep(0.80, 0.84, worn);
	if (art.a * edge * whole < 0.5) {
		discard;
	}
	ROUGHNESS = 0.92;
}
