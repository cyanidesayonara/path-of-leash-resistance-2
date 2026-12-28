shader_type spatial;
// Beach sand (docs/specs/barri-style.md, The beach): dry and pale, combed
// in bands by the morning's rake, trodden into dimples, damp and dark
// towards the water, where a thin sheet of surf runs up and slides back
// with a lace edge. `shore` is the waterline in world xz: a unit normal
// out to sea and its distance; the last value switches it on, and 2 bends
// it. A square with sand and no sea is left off.

uniform vec3 dry_color : source_color = vec3(0.76, 0.66, 0.49);
uniform vec3 wet_color : source_color = vec3(0.47, 0.37, 0.25);
uniform vec3 water_color : source_color = vec3(0.3, 0.6, 0.6);
uniform vec3 foam_color : source_color = vec3(0.93, 0.94, 0.9);

#include "res://world/shaders/shoreline.gdshaderinc"

instance uniform vec4 shore = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 corner = vec4(0.0);  // shore_round's

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// The sand's height, for shading alone: dimples, footprints and rake lines.
float relief(vec2 w, float raked, float dry) {
	float h = noise(w * 1.7) * 0.5 + noise(w * 4.3) * 0.25;
	// Rake lines run along the shore, fading where feet have been.
	h += (0.5 + 0.5 * sin(w.y * 26.0 + noise(w * 0.8) * 2.2)) * 0.16 * raked;
	// Footprints: a scatter of ovals, thicker off the raked lanes.
	vec2 cell = floor(w * 1.6);
	vec2 at = fract(w * 1.6) - 0.5 - (vec2(hash21(cell), hash21(cell + 3.7)) - 0.5) * 0.5;
	float turn = hash21(cell + 9.1) * 3.14159;
	at = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
	float foot = 1.0 - smoothstep(0.02, 0.3, length(at * vec2(1.7, 0.85)));
	h -= foot * step(0.6 + 0.3 * raked, hash21(cell + 5.5)) * 0.42;
	return h * dry;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz;
	// Metres of sand left before the water.
	float on = min(shore.w, 1.0);
	float along = dot(w, vec2(shore.y, -shore.x));
	float bend = step(1.5, shore.w) * shore_bay(along);
	float room = on > 0.5 ? shore.z + bend - dot(w, shore.xy) : 1000.0;
	if (corner.w > 0.0) {
		vec2 bent = shore_round(w, corner);
		along = bent.x;
		room = -bent.y;
	}
	float ragged = noise(vec2(along * 0.22, 3.0)) * 1.6 + noise(vec2(along * 0.9, 8.0)) * 0.5;
	// Two sets of waves run up out of step; each leaves the sand wet.
	float run_a = 0.5 + 0.5 * sin(TIME * 0.55 + noise(vec2(along * 0.07, 1.0)) * 5.0);
	float run_b = 0.5 + 0.5 * sin(TIME * 0.37 + 2.0 + noise(vec2(along * 0.05, 5.0)) * 6.0);
	float reach = 0.35 + ragged * 0.55 + max(run_a * 1.5, run_b * 1.9);
	float damp = 1.0 - smoothstep(3.0 + ragged, 6.2 + ragged, room);
	float sheet = 1.0 - smoothstep(reach - 0.12, reach + 0.02, room);

	float raked = smoothstep(0.42, 0.6, noise(w * vec2(0.03, 0.11) + 4.0)) * (1.0 - damp);
	float px = length(fwidth(w));
	float detail = 1.0 - smoothstep(0.05, 0.22, px);
	float grit = (hash21(mod(floor(w * 70.0), 512.0)) - 0.5) * 0.07 * (1.0 - smoothstep(0.005, 0.014, px));

	float e = 0.035;
	float dry = 1.0 - damp * 0.85;
	float h0 = relief(w, raked, dry);
	float hx = relief(w + vec2(e, 0.0), raked, dry);
	float hz = relief(w + vec2(0.0, e), raked, dry);
	vec3 bump = normalize(vec3((h0 - hx) * 1.3, 1.0, (h0 - hz) * 1.3));
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), bump, detail * (1.0 - sheet)));
	vec3 top = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (top.y > 0.9) {
		NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	}

	vec3 col = dry_color * (0.9 + 0.16 * noise(w * 0.16) + 0.1 * (h0 - 0.4) * detail + grit);
	col = mix(col, col * 1.05, raked);
	col = mix(col, wet_color * (0.92 + 0.16 * noise(w * 0.5)), damp * 0.85);
	// A tide line of weed and shell where the dry sand starts.
	float tide = abs(room - (5.4 + ragged));
	float weed = smoothstep(0.55, 0.8, noise(w * 6.0) * 0.6 + noise(w * 19.0) * 0.5);
	float wrack = (1.0 - smoothstep(0.0, 0.45, tide)) * weed * on;
	col = mix(col, wet_color * 0.7, wrack * 0.55);
	// The surf's sheet over the sand, and its foam.
	col = mix(col, mix(col, water_color, 0.5), sheet);
	float lip = (1.0 - smoothstep(0.02, 0.2, abs(room - reach))) * on;
	float lace = smoothstep(0.5, 0.75, noise(w * 5.0 + TIME * 0.15)) * sheet
		* smoothstep(reach - 1.5, reach, room);
	float foam = clamp(lip * (0.6 + 0.4 * noise(w * 9.0)) + lace * 0.6, 0.0, 1.0);
	ALBEDO = mix(col, foam_color, foam);
	ROUGHNESS = mix(mix(0.96, 0.55, damp), 0.12, sheet * (1.0 - foam));
	SPECULAR = mix(0.15, 0.5, max(damp, sheet));
}
