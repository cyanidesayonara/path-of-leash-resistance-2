shader_type spatial;
// Pieces that never match, set side by side (docs/specs/park-guell.md): the
// trencadis of the bench and the dragon, the rubble the terraces are built
// of, and, with leaves for pieces, a clipped hedge or a bed of flowers. Laid
// on the world, so neighbours join; every joint fades to its average far off.
// On something that moves they are laid on its own skin instead (`carried`):
// UV in meters, and COLOR for how much belly (r) and spots (g) there is.

uniform vec3 colors[6] : source_color;
uniform vec3 mortar : source_color = vec3(0.8, 0.77, 0.7);
uniform float cell = 0.09; // m, a piece
uniform float joint : hint_range(0.0, 0.5) = 0.07; // share of a piece
uniform float patch_size = 1.0; // m, how far one color holds
uniform float mixed : hint_range(0.0, 1.0) = 0.25; // pieces of another color
uniform float uneven : hint_range(0.0, 1.0) = 0.12; // shade, piece to piece
uniform float gloss : hint_range(0.0, 1.0) = 0.5;
uniform bool carried = false;
uniform vec3 belly : source_color = vec3(0.95);
uniform vec3 spot : source_color = vec3(0.85, 0.5, 0.2);

varying vec3 v_at;
varying vec3 v_normal;

vec2 hash22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

int color_of(vec2 id) {
	return int(floor(hash22(id + 7.3).x * 5.999));
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = abs(v_normal);
	vec2 at = n.y > max(n.x, n.z) ? v_at.xz : (n.x > n.z ? v_at.zy : v_at.xy);
	at = carried ? UV : at;
	vec2 p = at / cell;
	float fw = max(length(dFdx(p)), length(dFdy(p)));
	float told = 1.0 - smoothstep(0.35, 1.1, fw);
	vec2 whole = floor(p);
	vec2 part = fract(p);
	float near = 9.0;
	float next = 9.0;
	vec2 id = whole;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + 0.12 + 0.76 * hash22(whole + o) - part);
			if (d < near) {
				next = near;
				near = d;
				id = whole + o;
			} else if (d < next) {
				next = d;
			}
		}
	}
	vec2 roll = hash22(id + 91.7);
	vec2 bent = at + 0.35 * patch_size * vec2(sin(at.y * 2.1 / patch_size), sin(at.x * 1.7 / patch_size));
	vec3 field = colors[color_of(floor(bent / patch_size))];
	vec3 piece = roll.x < mixed ? colors[color_of(id)] : field;
	piece *= 1.0 + (roll.y - 0.5) * 2.0 * uneven;
	float gap = 1.0 - smoothstep(joint, joint + 0.08 + fw, next - near);
	vec3 mean = mix(field, (colors[0] + colors[1] + colors[2] + colors[3] + colors[4] + colors[5]) / 6.0, mixed);
	if (carried) {
		// a piece is one color or the other, whatever line runs across it
		float choice = 0.2 + 0.6 * fract(roll.x * 7.0 + roll.y);
		piece = mix(piece, spot * (0.9 + 0.2 * roll.y), step(choice, COLOR.g));
		piece = mix(piece, belly * (0.92 + 0.12 * roll.y), step(choice, COLOR.r));
		mean = mix(mix(mean, spot, COLOR.g), belly, COLOR.r);
	}
	ALBEDO = mix(mix(mean, mortar, joint * 1.6), mix(piece, mortar, gap), told);
	ROUGHNESS = mix(0.95, 0.35, gloss * (1.0 - gap * told));
	SPECULAR = 0.2 + 0.3 * gloss;
}
